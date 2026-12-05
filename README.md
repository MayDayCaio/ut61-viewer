# UT61 Viewer

**English** · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md)

A native macOS app that shows live readings from a **UNI-T UT61B+ / UT61D+ / UT61E+** multimeter connected through its USB cable.

The official UNI-T software only runs on Windows. UT61 Viewer gives Mac users a clean, live view of the meter with a chart, statistics and CSV export.

![UT61 Viewer screenshot](docs/screenshot.png)

▶️ [Watch the 30-second promo video (Spanish narration)](https://github.com/MayDayCaio/ut61-viewer/releases/download/v1.0.0/UT61-Viewer-promo-es.mp4)

## Features

- Large live display with the measurement mode and unit
- Min, max, average and sample count
- Live chart of the last 120 seconds
- **Hold** (Space) freezes the reading
- **Relative** mode (⌘D) shows the difference from a reference value, like the REL key on the meter
- **Meter** menu with every action and its shortcut: Reset Statistics (⌘R), Mini Window (⇧⌘M), Export CSV (⌘S) and Export Chart Image (⌘E)
- Export the readings as CSV or the chart as a PNG image
- Clear connection status: cable unplugged, cable in use by another app, USB output off on the meter, or cable not responding
- Keeps reading while the window is hidden or on another desktop
- Settings (⌘,): language, chart history, update rate, keep window on top and menu bar reading
- Live reading in the menu bar, which keeps working when the main window is closed
- Mini window (⇧⌘M): a small floating reading that stays on top on every desktop. Double-click it to open the main window
- Alarms: set a low and/or high limit and get a sound and a notification when the reading goes out of range
- Checks GitHub once a day for a new version (you can turn it off in Settings), and **Check for Updates…** in the app menu
- VoiceOver labels for the reading, the status and the mini window
- Available in English, Spanish and Brazilian Portuguese. It follows the macOS language by default, and you can change it in Settings

## Supported hardware

| Item | Status |
|------|--------|
| UNI-T UT61B+ | Tested |
| UNI-T UT61D+ / UT61E+ | Same protocol, not tested yet |
| USB cable with WCH CH9329 chip (`1a86:e429`) | Tested |
| USB cable with Silicon Labs CP2110 chip (`10c4:ea80`) | Not supported yet |

To find out which cable you have, run `system_profiler SPUSBDataType` and look for `WCH UART TO KB-MS` (CH9329) or `CP2110`.

## Requirements

- macOS 14 Sonoma or later
- Xcode with Swift 6 (only to build from source)

## Install

1. Download the latest `UT61-Viewer-vX.Y.Z.dmg` from [Releases](https://github.com/MayDayCaio/ut61-viewer/releases/latest).
2. Open the disk image and drag **UT61 Viewer** to **Applications**.
3. Open the app. The first time, macOS warns that it cannot verify the developer, because the app is not notarized by Apple. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

The app is a universal binary and runs on both Apple silicon and Intel Macs.

## Build from source

```sh
git clone https://github.com/MayDayCaio/ut61-viewer.git
cd ut61-viewer
./build-app.sh
open "UT61 Viewer.app"
```

Run the tests with `swift test`. To build the disk image, run `scripts/make-dmg.sh` after `./build-app.sh`.

## Releasing

Push a tag such as `v1.0.0`. The release workflow runs the tests, builds the app and publishes the `.dmg` on GitHub Releases.

## Usage

1. Plug the USB cable into the Mac and attach the optical end to the back of the meter.
2. Turn on USB data output on the meter. An indicator appears on its display. The meter turns it off again when it powers off.
3. Open UT61 Viewer. The status pill turns green (**Live**) when readings arrive.

## Troubleshooting

| Status | What to do |
|--------|------------|
| Plug in the cable | The Mac does not see the cable. Plug it in directly, without a hub. |
| Cable in use by another app | Only one program can use the cable at a time. Close the other one. |
| Turn on USB on the meter | The cable works but the meter is not answering. Turn on USB output and check that the optical end is fully inserted. |
| Cable not responding — replug it | The cable chip has hung. Unplug it, wait a few seconds and plug it back in. |

## Protocol

The UT61+ cable with the WCH CH9329 chip shows up as a vendor-defined HID device (usage page `0xFFA0`) with 64-byte input, output and feature reports and no report IDs. It is not a serial port, so it does not appear under `/dev/cu.*`.

**Request.** Send a 64-byte output report: the first byte is the payload length, followed by the payload and zero padding.

```
06 AB CD 03 5E 01 D9 00 00 … (64 bytes)
```

**Response.** The meter answers with a 64-byte input report:

| Byte | Meaning | Example (24.04 V DC) |
|------|---------|----------------------|
| 0 | Payload length | `13` |
| 1–2 | Header | `AB CD` |
| 3 | Frame length | `10` |
| 4 | Mode | `02` (DC V) |
| 5 | Range, as ASCII digit | `31` (`'1'`) |
| 6–12 | Display text, ASCII | `20 20 32 34 2E 30 34` (`"  24.04"`) |
| 13+ | Flags and checksum | — |

Mode codes: `0` AC V, `1` AC mV, `2` DC V, `3` DC mV, `4` Hz, `5` duty %, `6` Ω, `7` continuity, `8` diode, `9` capacitance, `10` °C, `11` °F, `12` DC µA, `13` AC µA, `14` DC mA, `15` AC mA, `16` DC A, `17` AC A, `18` hFE, `19` live wire, `20` NCV, `21` LoZ V.

The unit prefixes for resistance, capacitance and frequency are inferred from the range code and have not been verified on a real meter yet. Corrections are welcome.

## Privacy

The app only talks to the meter over USB. The only network request is the update check, which asks `api.github.com` for the latest release of this project. It sends nothing about you or your readings, and you can turn it off in Settings.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [changelog](CHANGELOG.md). Issues and pull requests are welcome, especially:

- Testing with a UT61D+ or UT61E+
- Support for the CP2110 cable
- Verifying the unit prefixes per range

## License

[MIT](LICENSE)

## Disclaimer

This is an independent open-source project. It is not affiliated with, endorsed by, or sponsored by UNI-T (Uni-Trend Technology). UNI-T and UT61 are trademarks of their respective owner and are used here only to describe compatible hardware.
