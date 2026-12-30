#!/bin/zsh
# Builds build/MenuBarCat.app (Command Line Tools are enough, no Xcode needed).
# With --release it runs on Apple silicon and Intel, and is also zipped for sharing.
set -e
cd "$(dirname "$0")"
version=$(<VERSION)
flags=(${=SWIFT_FLAGS})   # extra options for swift build; Homebrew passes --disable-sandbox
if [[ "$1" == --release ]]; then archs=(arm64 x86_64); else archs=($(uname -m)); fi
bins=() jobs=()
for a in $archs; do   # each has its own scratch folder, so they can build side by side
  swift build $flags -c release --triple $a-apple-macosx14.0 --scratch-path .build/$a & jobs+=($!)
done
for j in $jobs; do wait $j; done
for a in $archs; do
  bins+=("$(swift build $flags -c release --triple $a-apple-macosx14.0 --scratch-path .build/$a --show-bin-path)/MenuBarCat")
done
app=build/MenuBarCat.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
lipo -create $bins -output "$app/Contents/MacOS/MenuBarCat"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MenuBarCat</string>
<key>CFBundleIdentifier</key><string>io.github.thisis-manan.MenuBarCat</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleName</key><string>MenuBarCat</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
codesign --force --sign - "$app"
echo "Built $PWD/$app"
if [[ "$1" == --release ]]; then
  ditto -c -k --keepParent "$app" build/MenuBarCat.zip
  echo "Zipped $PWD/build/MenuBarCat.zip"
fi
