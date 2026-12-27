#!/bin/sh
# tools/build.sh <debug|production> <simulator|device> [server]: builds for iPhone and looks inside the result. `simulator` also opens it there.
set -eu
cd "$(dirname "$0")/.."
. tools/sdk.sh
variant=$1; place=$2; server=${3:-}
node tools/variant.mjs "$variant" ${server:+"$server"}
# DRESS=android wears the Android look on the simulator (debug build only)
common="-t lib/main_$variant.dart --dart-define-from-file=config/build.json ${DRESS:+--dart-define=DRESS=$DRESS}"

# no path of this machine in the app: tools/nameless.mjs
flutter pub get >/dev/null
packages=.dart_tool/package_config.json
cp "$packages" "$packages.before"
trap 'mv -f "$packages.before" "$packages"' EXIT
node tools/nameless.mjs
# work kept from a build that knew the list by its path leaves the plugins unregistered, and the app then stays on an empty screen
kept=.dart_tool/flutter_build
if [ "$variant" = production ] || [ ! -e "$kept/nameless" ]; then
  rm -rf "$kept"
  mkdir -p "$kept"
  touch "$kept/nameless"
fi

if [ "$place" = simulator ]; then
  flutter build ios --simulator --debug --no-pub $common
  app=build/ios/iphonesimulator/Runner.app
else
  # names are changed and the symbols kept beside the build, to read a crash report with; unsigned until there is a store account
  flutter build ios --release --no-pub --no-codesign --obfuscate --split-debug-info=symbols/ios $common
  app=build/ios/iphoneos/Runner.app
fi
node tools/check-bundle.mjs "$variant" "$app"
if [ "$place" = simulator ]; then
  id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
  xcrun simctl install "${SIM:-booted}" "$app"
  xcrun simctl launch "${SIM:-booted}" "$id"
fi
