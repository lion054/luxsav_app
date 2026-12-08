# LuxSav Companion

The LuxSav travel app (Flutter), built on the Motel UI kit.
See docs/MERGE_PLAN.md for how the kit is being turned into LuxSav.

## Cross-platform layout

iOS keeps the Android title and top-bar alignment: titles stay left, leading
controls stay left, and actions stay right. Standard bars use the shared theme;
photo headers also set `FlexibleSpaceBar.centerTitle` explicitly. Keep native
safe-area insets and existing navigation gestures intact.

Check header alignment with `flutter test test/header_alignment_test.dart`.

## iOS store release

LuxSav updates existing App Store Connect app `1320755733`, whose bundle ID is
`com.tsoka.test`, using signing team `2M82MPM4BW`. Its previous released version
is `9`, so the iOS release uses `10.0.0` rather than the Android version.

The release uses the `LuxSav Store` Apple registration in Firebase project
`luxsavcom`. Its downloaded configuration is in `ios/Runner/GoogleService-Info.plist`;
`dart_defines.json` and `ios/Flutter/GoogleSignIn.xcconfig` contain the matching
public Google OAuth client IDs. Keep these configurations together; do not
substitute another app's Firebase configuration or add OAuth client secrets.

```sh
flutter build ipa --release --build-name=10.0.0 --build-number=14 \
  --dart-define-from-file=dart_defines.json \
  --export-options-plist=ios/ExportOptions.plist
```

Build numbers must be unused in App Store Connect. The Podfile pins the published
Firebase `12.19.0` SDK because the `12.19.3` patch does not include matching
Analytics, Messaging or Crashlytics pods. Keep upload credentials outside the
project. Validate and upload the resulting IPA with Xcode's `xcrun altool`;
an upload is not an App Review submission or approval.

The app and pods target iOS 15.6 or later; the Podfile raises older pod deployment
targets to this existing app minimum so current Xcode can archive them.
