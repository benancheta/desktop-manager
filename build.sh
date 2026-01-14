#!/bin/bash

set -e

echo "Building Desktop Manager..."

# Build the Swift package
swift build -c release

# Create app bundle structure
APP_DIR="DesktopManager.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# Copy executable
cp ".build/release/DesktopManager" "$APP_DIR/Contents/MacOS/"

# Copy Info.plist
cp "Sources/DesktopManager/Info.plist" "$APP_DIR/Contents/"

# Create PkgInfo
echo -n "APPL????" > "$APP_DIR/Contents/PkgInfo"

echo "Build complete! App bundle created at: $APP_DIR"
echo ""
echo "To run the app:"
echo "  open $APP_DIR"
echo ""
echo "To install to Applications:"
echo "  cp -r $APP_DIR /Applications/"
echo ""
echo "NOTE: You will need to grant Accessibility permissions in:"
echo "  System Settings > Privacy & Security > Accessibility"
