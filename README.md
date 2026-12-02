# UT61 Viewer

Native macOS app (SwiftUI) that shows live readings from a UNI-T UT61B+/D+/E+ multimeter connected through its USB cable (WCH CH9329, `1a86:e429`).

## Features

- Large live display with mode and unit
- Min, max, average and sample count
- Chart of the last 120 seconds
- Hold (Space), Reset (⌘R), Export CSV (⌘S)
- Connection status: cable unplugged, cable in use by another app, meter USB off, cable not responding

## Build

Requires macOS 14+ and Xcode / Swift 6.

```sh
./build-app.sh      # builds "UT61 Viewer.app"
swift test          # parser tests
```

## Usage notes

- Turn on USB data output on the meter (an indicator appears on its display).
- Only one program can use the cable at a time.
- If the status shows "Cable not responding", unplug and replug the cable.
- Unit prefixes for resistance, capacitance and frequency are inferred from the range code and have not been verified on a real meter yet.

## License

[MIT](LICENSE)

## Disclaimer

This is an independent open-source project. It is not affiliated with, endorsed by, or sponsored by UNI-T (Uni-Trend Technology). UNI-T and UT61 are trademarks of their respective owner and are used here only to describe compatible hardware.
