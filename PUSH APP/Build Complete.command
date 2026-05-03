#!/bin/bash

# PUSH APP - Complete Build & DMG Script
# Erstellt sowohl eine .app als auch eine .dmg Datei

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "🚀 PUSH APP - Complete Build Script"
echo "=================================="
echo ""

# Check if Xcode is installed
if [ ! -d "/Applications/Xcode.app" ]; then
    echo "❌ Xcode nicht gefunden!"
    echo ""
    echo "Xcode ist erforderlich um die App zu bauen."
    echo ""
    echo "So installierst du Xcode:"
    echo "1. Öffne den Mac App Store"
    echo "2. Suche nach 'Xcode'"
    echo "3. Klicke 'Installieren'"
    echo "4. Starte Xcode einmal und akzeptiere die Lizenz"
    echo ""
    echo "Danach dieses Script erneut ausführen!"
    read -p "Drücke Enter zum Schließen..."
    exit 1
fi

echo "✅ Xcode gefunden!"
echo ""

# Clean previous builds
rm -rf build Output

# Create directories
mkdir -p Output DMG_Temp/PUSH\ APP

echo "📦 Baue PUSH APP..."
echo ""

# Build the project
xcodebuild -project PUSH_APP.xcodeproj \
    -scheme PUSH_APP \
    -configuration Release \
    -derivedDataPath build \
    archive 2>&1 | tail -20

BUILD_RESULT=$?

if [ $BUILD_RESULT -eq 0 ]; then
    echo ""
    echo "✅ Build erfolgreich!"
    echo ""

    # Export the app
    echo "📦 Exportiere App Bundle..."
    xcodebuild -exportArchive \
        -archivePath build/PUSH_APP.xcarchive \
        -exportPath "Output/PUSH APP.app" \
        -exportFormat app 2>&1 | tail -5

    if [ $? -eq 0 ]; then
        echo ""
        echo "✅ App Bundle erstellt!"
        echo ""

        # Copy app to DMG temp
        cp -R "Output/PUSH APP.app" "DMG_Temp/PUSH APP/"
        cp "README_for_DMG.txt" "DMG_Temp/" 2>/dev/null

        # Create DMG
        echo "💿 Erstelle DMG Installer..."
        hdiutil create -volname "PUSH APP" \
            -srcfolder DMG_Temp \
            -ov -format ULFO \
            -resize 100MB \
            "Output/PUSH_APP_v1.0.dmg" 2>&1 | tail -10

        if [ -f "Output/PUSH_APP_v1.0.dmg" ]; then
            echo ""
            echo "🎉🎉🎉 FERTIG! 🎉🎉🎉"
            echo ""
            echo "Deine Dateien:"
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo "📱 App Bundle:"
            echo "$SCRIPT_DIR/Output/PUSH APP.app"
            echo ""
            echo "💿 DMG Installer:"
            echo "$SCRIPT_DIR/Output/PUSH_APP_v1.0.dmg"
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo ""
            echo "Doppelklicke die App oder DMG zum Installieren!"
            echo ""

            # Open Output folder
            open Output
        fi
    fi
else
    echo ""
    echo "❌ Build fehlgeschlagen"
    echo "Fehlermeldungen findest du oben."
fi

# Cleanup
rm -rf DMG_Temp

echo ""
read -p "Drücke Enter zum Schließen..."