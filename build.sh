#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "🔧 Building FrameIt.app..."
echo ""

# Regenerate xcodeproj in case files changed
python3 generate_xcodeproj.py

# Build
xcodebuild \
    -project FrameIt.xcodeproj \
    -scheme FrameIt \
    -configuration Release \
    -derivedDataPath build \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO \
    build 2>&1 | grep -E "(error:|warning:|BUILD SUCCEEDED|BUILD FAILED)" | grep -v "^$"

APP_PATH=$(find build -name "FrameIt.app" -maxdepth 5 | head -1)

if [ -z "$APP_PATH" ]; then
    echo "❌ Build failed"
    exit 1
fi

# Copy .icns into the bundle so the Dock shows the icon
if [ -f "FrameIt/FrameIt.icns" ]; then
    cp "FrameIt/FrameIt.icns" "$APP_PATH/Contents/Resources/FrameIt.icns"
fi

echo ""
echo "✅ FrameIt.app built at:"
echo "   $APP_PATH"
echo ""

read -p "Copy to /Applications? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    cp -R "$APP_PATH" /Applications/
    echo "✅ Installed to /Applications/FrameIt.app"
    open /Applications/FrameIt.app
else
    open "$APP_PATH"
fi
