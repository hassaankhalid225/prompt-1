# Tapish app

The Flutter app for Android, iOS and web. The project rules are in `/CLAUDE.md`.

```
flutter pub get
flutter run -d chrome          # or an Android device
flutter analyze --fatal-infos
flutter test                   # add --update-goldens after a wanted change of look
flutter test integration_test -d <device>
```

The app starts in Demo Mode and needs no key and no account. The component gallery is at
`/gallery` and the text test page at `/gallery/text`, in debug builds and in builds made with
`--dart-define=GALLERY=true`.

## Folders

| Folder | Holds |
|---|---|
| `lib/core/design` | Colours, type, icons (generated) and shared components |
| `lib/core/format` | The only code that writes dates, times, numbers and amounts |
| `lib/core/router` | Addresses |
| `lib/features/<name>/{domain,data,presentation}` | One folder per feature |
| `lib/l10n/app_en.arb` | Every word a user sees |
| `assets/demo/workspace.json` | The sample workspace |

## Generated files

| After a change to | Run |
|---|---|
| `docs/design/reference/tokens.css` or `icons.svg` | `dart run tool/generate_design.dart` |
| `lib/l10n/app_en.arb` | `flutter gen-l10n && dart run tool/generate_long_text.dart` |
| `docs/design/reference/brand/` | `node tool/render_icons.js` |
