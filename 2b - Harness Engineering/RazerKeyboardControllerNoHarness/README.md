# Razer Pink

A small native macOS app for setting a Razer Cynosa Chroma (USB VID:PID `1532:022A`) to static pink (`#FF69B4`) and choosing brightness.

## Run

Requires macOS 13 or newer and Swift 5.9 or newer. From this folder:

```sh
swift run RazerPink
```

Choose brightness and click **Apply pink**. The app targets the keyboard's vendor HID interface and does not replace or capture normal keyboard input. Connect the Cynosa Chroma before applying settings.

## Protocol notes

The packet format, transaction ID, mode command, and extended lighting commands follow the OpenRazer support for the Cynosa Chroma. The included protocol tests use a recording mock transport, so they can check report construction without a physical keyboard. A successful macOS HID write confirms delivery to the HID interface; the app cannot confirm the keyboard's resulting light state without reading a device response.
