#include "crazerusb.h"

#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/usb/IOUSBLib.h>
#include <IOKit/usb/IOUSBHostFamilyDefinitions.h>
#include <stdlib.h>

/* A wedged device must not hang the CLI: give every control request 1 s. */
#define CRZ_REQUEST_TIMEOUT_MS 1000

struct crz_device {
    IOUSBDeviceInterface182 **intf;
    int opened;
};

static void set_int(CFMutableDictionaryRef dict, CFStringRef key, int value) {
    CFNumberRef n = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &value);
    CFDictionarySetValue(dict, key, n);
    CFRelease(n);
}

static CFMutableDictionaryRef usb_matching(uint16_t vid, int pid /* -1 = any */) {
    /* IOUSBHostDevice is the USB device class on macOS 10.11 and later. */
    CFMutableDictionaryRef dict = IOServiceMatching(kIOUSBHostDeviceClassName);
    if (!dict) return NULL;
    set_int(dict, CFSTR(kUSBVendorID), vid);
    if (pid >= 0) set_int(dict, CFSTR(kUSBProductID), pid);
    return dict;
}

int crz_list_products(uint16_t vid, uint16_t *pids, int max) {
    CFMutableDictionaryRef dict = usb_matching(vid, -1);
    if (!dict) return -1;
    io_iterator_t it = 0;
    /* IOServiceGetMatchingServices consumes one reference to dict. */
    if (IOServiceGetMatchingServices(kIOMainPortDefault, dict, &it) != KERN_SUCCESS) return -1;
    int n = 0;
    io_service_t svc;
    while ((svc = IOIteratorNext(it))) {
        CFTypeRef prop = IORegistryEntryCreateCFProperty(svc, CFSTR(kUSBProductID), kCFAllocatorDefault, 0);
        if (prop) {
            int pid = 0;
            if (CFGetTypeID(prop) == CFNumberGetTypeID() &&
                CFNumberGetValue((CFNumberRef)prop, kCFNumberIntType, &pid) && n < max) {
                pids[n++] = (uint16_t)pid;
            }
            CFRelease(prop);
        }
        IOObjectRelease(svc);
    }
    IOObjectRelease(it);
    return n;
}

kern_return_t crz_open(uint16_t vid, uint16_t pid, crz_device **out) {
    *out = NULL;
    CFMutableDictionaryRef dict = usb_matching(vid, pid);
    if (!dict) return kIOReturnError;
    io_service_t svc = IOServiceGetMatchingService(kIOMainPortDefault, dict); /* consumes dict */
    if (!svc) return kIOReturnNoDevice;

    IOCFPlugInInterface **plugin = NULL;
    SInt32 score = 0;
    kern_return_t kr = IOCreatePlugInInterfaceForService(svc, kIOUSBDeviceUserClientTypeID,
                                                         kIOCFPlugInInterfaceID, &plugin, &score);
    IOObjectRelease(svc);
    if (kr != KERN_SUCCESS || !plugin) return kr != KERN_SUCCESS ? kr : kIOReturnError;

    IOUSBDeviceInterface182 **intf = NULL;
    HRESULT hr = (*plugin)->QueryInterface(plugin, CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID182),
                                           (LPVOID *)&intf);
    IODestroyPlugInInterface(plugin);
    if (hr != S_OK || !intf) return kIOReturnError;

    crz_device *dev = calloc(1, sizeof *dev);
    if (!dev) {
        (*intf)->Release(intf);
        return kIOReturnNoMemory;
    }
    dev->intf = intf;
    /* Like librazermacos: try to open, but continue if the open fails, because the HID driver
       may hold the device. Control requests on the default pipe can still succeed, and
       crz_control reports the real result. */
    dev->opened = ((*intf)->USBDeviceOpen(intf) == kIOReturnSuccess);
    *out = dev;
    return KERN_SUCCESS;
}

kern_return_t crz_control(crz_device *dev, uint8_t bmRequestType, uint8_t bRequest,
                          uint16_t wValue, uint16_t wIndex,
                          uint8_t *data, uint16_t length, uint32_t *transferred) {
    if (!dev || !dev->intf) return kIOReturnNotOpen;
    IOUSBDevRequestTO req = {0};
    req.bmRequestType = bmRequestType;
    req.bRequest = bRequest;
    req.wValue = wValue;
    req.wIndex = wIndex;
    req.wLength = length;
    req.pData = data;
    req.noDataTimeout = CRZ_REQUEST_TIMEOUT_MS;
    req.completionTimeout = CRZ_REQUEST_TIMEOUT_MS;
    kern_return_t kr = (*dev->intf)->DeviceRequestTO(dev->intf, &req);
    if (transferred) *transferred = req.wLenDone;
    return kr;
}

void crz_close(crz_device *dev) {
    if (!dev) return;
    if (dev->intf) {
        if (dev->opened) (*dev->intf)->USBDeviceClose(dev->intf);
        (*dev->intf)->Release(dev->intf);
    }
    free(dev);
}
