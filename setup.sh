#!/bin/bash

# FrameIt Setup Script
# Creates the Xcode project structure

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_NAME="FrameIt"
PROJECT_DIR="$SCRIPT_DIR"

echo "🔧 Setting up $PROJECT_NAME..."
echo ""

# Check if we have the required directories
if [ ! -d "$PROJECT_DIR/FrameIt" ]; then
    echo "❌ Source files not found in $PROJECT_DIR/FrameIt"
    exit 1
fi

echo "✅ Source files found:"
echo "   - Models"
echo "   - Views"
echo "   - Services"
echo ""

echo "📝 Manual Setup Required:"
echo ""
echo "To create the Xcode project, follow these steps:"
echo ""
echo "1. Open Xcode"
echo "2. Go to File → New → Project"
echo "3. Select macOS → App"
echo "4. Set the following:"
echo "   - Product Name: FrameIt"
echo "   - Organization Identifier: com.frameit (or your own)"
echo "   - Language: Swift"
echo "   - Uncheck: Core Data, CloudKit, Include Tests"
echo "5. Choose where to save (suggest: ~/FrameIt)"
echo "6. Click Create"
echo ""
echo "7. Delete the default files (AppDelegate, ContentView, Assets, etc.)"
echo "8. Drag all files from this FrameIt/ directory into the Xcode project"
echo "   (Make sure 'Copy items if needed' is checked)"
echo ""
echo "9. Build and run with Cmd+R"
echo ""
echo "Alternatively, you can use this command to open Xcode:"
echo "open -a Xcode '$PROJECT_DIR'"
echo ""
echo "Happy framing! 🎬"
