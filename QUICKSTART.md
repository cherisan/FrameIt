# FrameIt - Quick Start Guide

## Getting Started in 5 Minutes

### Step 1: Open Xcode

```bash
open -a Xcode ~/FrameIt
```

### Step 2: Create a New Project

1. **File** → **New** → **Project**
2. Choose **macOS** → **App**
3. Configure:
   - Product Name: `FrameIt`
   - Organization Identifier: `com.frameit` (or your domain)
   - Language: **Swift**
   - Uncheck: "Core Data", "CloudKit", "Include Tests"
4. Click **Create** and choose where to save

### Step 3: Import the Source Files

1. Delete the default files Xcode created (AppDelegate, ContentView, Assets, LaunchScreen, etc.)
2. In Finder, open the `FrameIt` folder from this repo
3. Drag all files from the `FrameIt/` subfolder into your Xcode project
   - Make sure **"Copy items if needed"** is checked
   - Make sure **"Add to targets"** includes FrameIt

### Step 4: Build and Run

Press **⌘R** or click the Play button in Xcode.

## Verification Checklist

After the app launches, test these features:

- [ ] **Drag & Drop**: Drag an image from Finder onto the app
- [ ] **File Picker**: Click "Choose Image" button and select an image
- [ ] **Canvas Sizing**: Change aspect ratio from 16:9 to 1:1 and back
- [ ] **Custom Size**: Select "Custom" and change width/height
- [ ] **Crop Mode**: Toggle the "Crop Mode" switch and try dragging the handles
- [ ] **Padding**: Adjust padding sliders and see the padding change
- [ ] **Link Sides**: Toggle "Link Sides" and adjust - should move all sliders together
- [ ] **Background**: Switch between Solid, Gradient, and Transparent
- [ ] **Export PNG**: Click "Save PNG" and verify the saved file
- [ ] **Export JPG**: Adjust quality slider and save
- [ ] **Export HTML**: Click "Copy HTML" and paste into a text editor

## Troubleshooting

### "Cannot find module" errors

Make sure all files are added to the FrameIt target:
1. Select each file in Xcode
2. In the File Inspector (right panel), under Target Membership, check "FrameIt"

### Preview fails to load

This is normal for complex SwiftUI views. The app will still build and run.

### Image doesn't appear

Make sure you've dragged an image into the app. Try:
- Dragging a PNG/JPG file from Finder
- Pasting from clipboard (⌘V)
- Using the "Choose Image" button

## Next Steps

After verifying everything works:

1. Review the implementation of each feature
2. Customize colors, spacing, or UI elements to match your style
3. Consider adding:
   - Undo/Redo (use UndoManager)
   - Preset saving
   - WebP export
   - Batch processing

## Development Notes

### Key Files

- **FrameItApp.swift**: App entry point
- **ContentView.swift**: Main UI layout
- **Models/FrameState.swift**: App state management
- **Views/**: All UI components
- **Services/ImageExporter.swift**: Image export logic
- **Services/HTMLExporter.swift**: HTML generation

### Architecture

- Uses SwiftUI's `@State` and `@Binding` for state management
- Canvas rendering uses `NSGraphicsContext` for pixel-perfect output
- Normalized coordinates (0...1) for crop rect to be independent of image size

## Getting Help

If you encounter issues:

1. Check the Xcode build log for specific errors
2. Verify all files are in the correct folders
3. Try cleaning the build folder (⌘⇧K)
4. Make sure macOS 14+ and Xcode 15+ are installed

Happy framing! 🎬
