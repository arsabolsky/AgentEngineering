# razerctl — Razer Cynosa Chroma control (design)

Date: 2026-12-10

## Goal

A Swift package with a CLI, `razerctl`, that sets a Razer Cynosa Chroma
keyboard (USB 0x1532:0x022A) to a static color and sets its brightness.
Default action `razerctl pink` = static RGB(255, 20, 147) (#FF1493) at brightness 255.

Constraint: the developer has no physical access to the keyboard. Everything
must be verifiable without hardware: protocol bytes against reference vectors,
device logic against a mock transport, and real IOKit code paths against
"device not present".

## Protocol (source: openrazer razerkbd_driver.c / razerchromacommon.c, razer-macos)

90-byte report:

| Offset | Field |
|---|---|
| 0 | status (0x00 for a new command) |
| 1 | transaction_id: 0x3F for Cynosa Chroma |
| 2-3 | remaining_packets (big-endian), 0 |
| 4 | protocol_type, 0 |
| 5 | data_size |
| 6 | command_class |
| 7 | command_id |
| 8-87 | arguments[80] |
| 88 | crc = XOR of bytes 2..87 |
| 89 | reserved, 0 |

Commands (extended matrix, VARSTORE = 0x01, BACKLIGHT_LED = 0x05):

- Static: class 0x0F, id 0x02, size 0x09, args `[01, 05, 01, 00, 00, 01, R, G, B]`.
- Brightness: class 0x0F, id 0x04, size 0x03, args `[01, 05, level]`, where level is 0–255, unscaled.

Reference vectors (CRC verified independently):

- Static (255, 20, 147) → CRC 0x78.
- Brightness 255 → CRC 0xF3.

Transfer:

1. SET_REPORT: bmRequestType 0x21, bRequest 0x09, wValue 0x0300, wIndex 0x01, length 90.
2. Wait 600 µs.
3. GET_REPORT: 0xA1, 0x01, 0x0300, 0x01, length 90.

Response status:

| Status | Meaning |
|---|---|
| 0x01 | busy (OK) |
| 0x02 | success |
| 0x03 | failure |
| 0x04 | timeout |
| 0x05 | not supported |

Response validation: the response's remaining_packets, command_class and
command_id must match the request. If the status is not OK or the echo does
not match, retry up to 5 attempts in total, with 10 ms between attempts.

## Architecture

SwiftPM package, macOS 13+, Swift tools 6.0.

- **`RazerProtocol`** (pure Swift, no IOKit)
  - `RazerReport`: builds the 90-byte frame, computes the CRC, parses responses.
  - `RazerCommand` factory: `.staticColor(RGB)`, `.brightness(UInt8)`.
  - `RGB`: hex parsing (`#FF1493`, `FF1493`, `ff1493`); `RGB.pink`.
  - `Brightness`: percent (0–100) → byte (0–255), rounded.
  - `ResponseStatus` enum.
- **`CRazerUSB`** (C target)
  - IOUSBLib device-level `DeviceRequest` for SET_REPORT and GET_REPORT, on
    the first USB device matching VID/PID.
  - Returns a `kern_return_t`.
  - Exposes `crz_count_devices(vid, pid)`.
- **`RazerKit`**
  - `protocol Transport { var name: String; func sendFeatureReport([UInt8]) throws; func receiveFeatureReport() throws -> [UInt8] }`.
  - `USBTransport`: uses `CRazerUSB` with wIndex 0x01.
  - `HIDTransport`: IOHIDManager. Matches VID/PID, picks the interface with max
    feature report size ≥ 90, opens with `kIOHIDOptionsTypeNone`, and uses
    `IOHIDDeviceSetReport` / `IOHIDDeviceGetReport` with report ID 0 and the
    90 bytes.
  - `FallbackTransport([Transport])`: transports open lazily on first use.
    **Amended 2026-12-10 after final review.** A candidate is committed only
    after a full successful transaction (send, wait, receive, valid OK reply,
    including the per-transaction retries), not after the first successful send.
    If a transaction on an uncommitted candidate fails with any error,
    `RazerKeyboard` reruns the whole transaction on the next candidate (via the
    `FailoverTransport` protocol). If every candidate fails, it throws
    `deviceNotFound` only if all failed with `deviceNotFound`; otherwise the
    first error that isn't `deviceNotFound`. Once committed, errors propagate
    with no further failover.
  - `RazerKeyboard(transport:, sleeper:)`: `setStaticColor`, `setBrightness`.
    Runs the send → wait → receive → validate → retry loop. The sleeper is
    injectable, so tests don't actually sleep.
  - `RazerError`: `deviceNotFound`, `permissionDenied` (0xe00002e2),
    `notPrivileged` (0xe00002c1), `exclusiveAccess` (0xe00002c5),
    `ioFailure(IOReturn)`, `badResponse(status)`, `echoMismatch`.
    Each has a human-readable description.
  - `DeviceInfo` / `listDevices()` reports which Razer devices are attached.
- **`razerctl`** (executable, no third-party dependencies, manual argument parsing)

  | Command | Action |
  |---|---|
  | `razerctl pink [--brightness <0-100>]` | Static #FF1493 at the given brightness (default 100%) |
  | `razerctl color <hex> [--brightness <0-100>]` | Static color from a hex string |
  | `razerctl brightness <0-100>` | Set brightness only |
  | `razerctl list` | Show attached Razer devices |
  | `--dry-run` | Print the frames as hex, touch no hardware |
  | `--transport usb\|hid\|auto` | Choose the transport (default `auto`) |

  - Order of operations: brightness first, then color.
  - Exit codes: 0 = success, 1 = usage error, 2 = device not found, 3 = I/O or protocol error.

## Testing

- `RazerProtocolTests`: reference vectors (both full frames), CRC, hex parsing,
  brightness conversion, response parsing.
- `RazerKitTests`, using a `MockTransport` with recorded frames and scripted
  responses: the success path, busy accepted, retry on failure, giving up after
  5 attempts, echo mismatch, fallback ordering, and error mapping from IOReturn.
- CLI tests: the argument parser as a pure function (in a `RazerCLI` library
  target that the thin `razerctl` main calls), plus a `--dry-run` end-to-end
  check on the built binary.
- Hardware-absent smoke test: on this Mac, `razerctl pink` exits 2 with
  "not found", which proves the IOKit paths run.

## Out of scope

Effects other than static, per-key colors, other devices, a GUI, and persisting settings.
