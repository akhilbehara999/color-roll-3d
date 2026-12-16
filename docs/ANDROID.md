# Android packaging

The official Godot 4.8 editor and matching Android export template are required. Configure the Android SDK and Java SDK in Godot's Editor Settings, then export the **Android ARM64** preset. It exports unsigned so that no signing information is needed in the repository.

```sh
mkdir -p dist
godot --headless --editor --path . --import --quit
godot --headless --path . --export-release "Android ARM64" dist/Color-Roll-3D-unsigned.apk
```

For your own signed APK, use Android Build Tools to align the unsigned APK and sign it with your **own** keystore. Keep the keystore outside the checkout. Verify the signature and package before publishing. Use the same key for future upgrades to an installed app. Do not commit credentials.

```sh
zipalign -P 16 -f 4 dist/Color-Roll-3D-unsigned.apk dist/Color-Roll-3D-aligned.apk
apksigner sign --ks /secure/location/release.p12 --out dist/Color-Roll-3D.apk dist/Color-Roll-3D-aligned.apk
apksigner verify --verbose dist/Color-Roll-3D.apk
```

Package ID: `com.akgames.colorroll3d`. Version: `1.0.0` (code `1`). Architecture: `arm64-v8a`.
