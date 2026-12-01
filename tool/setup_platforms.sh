#!/usr/bin/env bash
# Generates the Android and iOS folders (if missing), then applies Chahut's
# app name and icons. Safe to run several times.
set -euo pipefail
cd "$(dirname "$0")/.."

had_widget_test=0
[ -f test/widget_test.dart ] && had_widget_test=1

if [ ! -d android ] || [ ! -d ios ]; then
  flutter create . --project-name chahut --org com.chahut --platforms android,ios --no-pub
fi

# flutter create adds a sample test that does not match this app.
if [ "$had_widget_test" -eq 0 ]; then
  rm -f test/widget_test.dart
fi

# App name shown under the icon.
manifest=android/app/src/main/AndroidManifest.xml
sed -i.bak 's/android:label="[^"]*"/android:label="Chahut"/' "$manifest" && rm -f "$manifest.bak"

# Online play needs the network in release builds too.
if ! grep -q 'android.permission.INTERNET' "$manifest"; then
  perl -0pi -e 's#(<manifest[^>]*>)#$1\n    <uses-permission android:name="android.permission.INTERNET"/>#' "$manifest"
fi

plist=ios/Runner/Info.plist
if grep -q CFBundleDisplayName "$plist"; then
  perl -0pi -e 's#(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)#${1}Chahut${2}#' "$plist"
fi

# Icons.
for dir in tool/icons/android/*/; do
  name=$(basename "$dir")
  mkdir -p "android/app/src/main/res/$name"
  cp "$dir/ic_launcher.png" "android/app/src/main/res/$name/ic_launcher.png"
done
cp tool/icons/ios/*.png ios/Runner/Assets.xcassets/AppIcon.appiconset/

echo "Android et iOS prêts."
