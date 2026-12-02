# Contributing

Thanks for your interest in UT61 Viewer. Issues and pull requests are welcome.

## Good first contributions

- Test the app with a UT61D+ or UT61E+ and report the result.
- Verify the unit prefixes for resistance, capacitance and frequency on each range.
- Add support for the Silicon Labs CP2110 cable.
- Improve the translations.

## Development

Requirements: macOS 14 or later and Xcode with Swift 6.

```sh
swift test          # run the tests
./build-app.sh      # build "UT61 Viewer.app"
open "UT61 Viewer.app"
```

Only one program can open the USB cable at a time. Quit any running copy of the app before you test a new build.

## Guidelines

- Keep changes small and focused, with tests for new logic.
- UI text goes through `Localizable.strings`. When you add a string, add it to all three files in `Resources/Localization/`. The tests fail if the files do not have the same keys.
- Documentation changes go into all three READMEs: `README.md` (English), `README.es.md` (Spanish) and `README.pt-BR.md` (Brazilian Portuguese).
- Use [Conventional Commits](https://www.conventionalcommits.org/) for commit messages, for example `feat: add CP2110 support` or `fix: parse negative readings`.
- Add a line to `CHANGELOG.md` under an `Unreleased` section.

## Reporting a bug

Include your macOS version, your meter model, the cable chip (run `system_profiler SPUSBDataType`), the status shown by the app and the steps to reproduce.
