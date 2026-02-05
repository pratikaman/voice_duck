#!/bin/bash
set -e

APP_NAME="VoiceDuck"
DMG_NAME="$APP_NAME-Installer"
VERSION="1.0.0"

# Check if app bundle exists
if [ ! -d "$APP_NAME.app" ]; then
    echo "Error: $APP_NAME.app not found. Run ./scripts/create-app.sh first."
    exit 1
fi

# Create a temporary directory for DMG contents
echo "Creating DMG..."
rm -rf dmg_temp
mkdir dmg_temp
cp -R "$APP_NAME.app" dmg_temp/

# Create a symbolic link to Applications
ln -s /Applications dmg_temp/Applications

# Create the DMG
rm -f "$DMG_NAME.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder dmg_temp -ov -format UDZO "$DMG_NAME.dmg"

# Cleanup
rm -rf dmg_temp

echo ""
echo "✅ Created $DMG_NAME.dmg"
echo ""
echo "Users can:"
echo "  1. Double-click the DMG to mount it"
echo "  2. Drag VoiceDuck to the Applications folder"
echo "  3. Eject the DMG"
