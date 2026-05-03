#!/bin/bash

# PUSH APP - Build Script
# Doppelklicken zum Bauen der App!

echo "🔨 PUSH APP - Build Script"
echo "=========================="
echo ""

# Check if Xcode is installed
if [ ! -d "/Applications/Xcode.app" ]; then
    echo "❌ Xcode nicht gefunden!"
    echo ""
    echo "Bitte installiere Xcode zuerst:"
    echo "1. Öffne den Mac App Store"
    echo "2. Suche nach 'Xcode'"
    echo "3. Klicke auf 'Installieren' (kostenlos)"
    echo "4. Starte Xcode und akzeptiere die Lizenzbedingungen"
    echo ""
    echo "Nachdem Xcode installiert ist, kannst du dieses Script erneut ausführen."
    echo ""
    read -p "Drücke Enter zum Schließen..."
    exit 1
fi

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "✅ Xcode gefunden!"
echo ""

# Create Output directory
mkdir -p Output

echo "📦 Baue PUSH APP..."
echo ""

# Build the project
xcodebuild -project PUSH_APP.xcodeproj \
    -scheme PUSH_APP \
    -configuration Release \
    -derivedDataPath build \
    archive 2>&1

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Build erfolgreich!"
    echo ""

    # Export the app
    echo "📦 Exportiere App Bundle..."
    xcodebuild -exportArchive \
        -archivePath build/PUSH_APP.xcarchive \
        -exportPath "Output/PUSH APP.app" \
        -exportFormat app 2>&1

    if [ $? -eq 0 ]; then
        echo ""
        echo "🎉 FERTIG!"
        echo ""
        echo "Die App befindet sich hier:"
        echo "$SCRIPT_DIR/Output/PUSH APP.app"
        echo ""
        echo "Doppelklicke auf die App um sie zu starten!"
        echo ""

        # Open the Output folder
        open "Output"

        read -p "Drücke Enter zum Schließen..."
    else
        echo "❌ Export fehlgeschlagen"
        read -p "Drücke Enter zum Schließen..."
        exit 1
    fi
else
    echo ""
    echo "❌ Build fehlgeschlagen"
    echo "Bitte überprüfe die Fehlermeldungen oben."
    read -p "Drücke Enter zum Schließen..."
    exit 1
fi