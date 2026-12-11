#ifndef CRAZERUSB_H
#define CRAZERUSB_H

#include <stdint.h>
#include <mach/kern_return.h>

/// Opaque handle to an opened IOUSBLib device interface.
typedef struct crz_device crz_device;

/// Writes up to `max` product IDs of attached USB devices with vendor `vid` into `pids`.
/// Returns the number written, or -1 if enumeration fails.
int crz_list_products(uint16_t vid, uint16_t *pids, int max);

/// Opens the first USB device matching vid/pid. Returns kIOReturnNoDevice when none is attached.
kern_return_t crz_open(uint16_t vid, uint16_t pid, crz_device **out);

/// Sends a control request on the default pipe (DeviceRequest).
kern_return_t crz_control(crz_device *dev, uint8_t bmRequestType, uint8_t bRequest,
                          uint16_t wValue, uint16_t wIndex,
                          uint8_t *data, uint16_t length, uint32_t *transferred);

void crz_close(crz_device *dev);

#endif
