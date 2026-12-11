# razerctl

Sets a Razer Cynosa Chroma keyboard (USB 1532:022A) to a static color and brightness on macOS.

## Build and run

```bash
swift build -c release
.build/release/razerctl pink                     # hot pink #FF1493, 100% brightness
.build/release/razerctl pink --brightness 60
.build/release/razerctl color 00FFAA             # quote "#00FFAA" if you include the '#'
.build/release/razerctl brightness 40
.build/release/razerctl list                     # attached Razer devices
.build/release/razerctl pink --dry-run           # print the 90-byte USB frames, touch nothing
```

`--transport usb|hid|auto` picks how to reach the keyboard. The default, `auto`, tries a
device-level USB control transfer (IOUSBLib, the method razer-macos uses) first, then the
IOHIDManager feature report.

Exit codes:

| Code | Meaning |
|---|---|
| 0 | OK |
| 1 | Usage error |
| 2 | Keyboard not found |
| 3 | USB or protocol error |

## Troubleshooting

- **"macOS denied access"**: grant Input Monitoring to your terminal app in
  System Settings > Privacy & Security, then retry.
- **"exclusive access"**: quit Razer Synapse or any other Razer tool, then retry.
- **Nothing changes, but the command succeeds**: try `--transport hid` and `--transport usb`
  separately, and report which one prints success.

## Protocol

These are the 90-byte Razer reports from openrazer's `razerkbd_driver.c`:

- Extended matrix, transaction id 0x3F, wIndex 1.
- Static color: class 0x0F, id 0x02.
- Brightness: class 0x0F, id 0x04.

## Development

`swift test` runs everything without hardware:

- protocol reference vectors;
- retry and fallback logic against scripted transports;
- CLI parsing and output;
- the real IOKit paths for the "no keyboard attached" case.

The design is in `docs/superpowers/specs/` and the plan in `docs/superpowers/plans/`.
