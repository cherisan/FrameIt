# FrameIt - macOS SwiftUI Image Framing Tool

A native macOS application for framing images with customizable canvas sizes, padding, backgrounds, and web-optimized exports.


<img width="1512" height="1040" alt="Screenshot 2026-05-12 at 00 23 18" src="https://github.com/user-attachments/assets/2d6117e3-40fb-43ec-a72b-acf70f194ef2" />


## Features

- 🖼️ Drag and drop image loading
- 📐 Customizable canvas with preset aspect ratios (16:9, 4:3, 1:1, Instagram) and custom dimensions
- ✏️ Advanced crop tool with draggable handles and live dimension display
- 🎨 Flexible padding controls with presets and individual side adjustment
- 🌈 Background options: solid color, gradient (3 directions), or transparent
- 🔄 Image repositioning with reset-to-center option
- 💾 Export as PNG, JPG (with quality control), or self-contained HTML/CSS
- 📱 Web-optimized image exports (file size balancing)

## System Requirements

- macOS 14+ (Sonoma)
- Xcode 15+
- Swift 5.9+

## Getting Started

### Option 1: Creating the Xcode Project

1. Open Xcode
2. Go to File → New → Project
3. Select "macOS" → "App"
4. Name it "FrameIt"
5. Delete the generated content files
6. Drag the source files from this directory into your Xcode project

### Option 2: Using the Setup Script

```bash
cd FrameIt
./setup.sh
```

This will create the Xcode project structure automatically.

## Building and Running

1. Open `FrameIt.xcodeproj` in Xcode
2. Select "FrameIt" as the target
3. Press `Cmd + R` to build and run

## Project Structure

```
FrameIt/
├── FrameIt/
│   ├── FrameItApp.swift             # App entry point
│   ├── ContentView.swift            # Main UI container
│   ├── Models/
│   │   └── FrameState.swift         # App state and enums
│   ├── Views/
│   │   ├── DragDropZone.swift       # Image drop area
│   │   ├── CanvasPreview.swift      # Canvas rendering
│   │   ├── CroppedImageView.swift   # Image display with crop
│   │   ├── CropOverlay.swift        # Crop handles and overlay
│   │   └── Panels/
│   │       ├── CanvasSizingPanel.swift
│   │       ├── CropPanel.swift
│   │       ├── PaddingPanel.swift
│   │       ├── BackgroundPanel.swift
│   │       ├── PositioningPanel.swift
│   │       └── ExportPanel.swift
│   └── Services/
│       ├── ImageExporter.swift      # PNG/JPG export
│       └── HTMLExporter.swift       # HTML export
└── README.md
```

## Usage

1. **Load an Image**: Drag and drop an image or use the file picker / paste from clipboard
2. **Adjust Canvas**: Select a preset aspect ratio or enter custom dimensions
3. **Crop & Position**: Toggle crop mode, drag handles to crop, drag image to reposition
4. **Add Padding**: Use presets or adjust individual sides
5. **Set Background**: Choose solid color, gradient, or transparent
6. **Export**: Select format and save or copy to clipboard

## Keyboard Shortcuts

- `Cmd + V`: Paste image from clipboard
- `Cmd + Shift + E`: Export (when available)

## Future Enhancements

- WebP export support
- Undo/Redo functionality
- Preset saving and loading
- Batch processing
- Filters and effects

## Development Notes

- State management uses SwiftUI's `@State` and `@Binding`
- Canvas rendering uses `NSGraphicsContext` for accurate WYSIWYG preview
- Image exports are rendered at canvas dimensions (no upscaling for web optimization)
- HTML exports use base64-encoded images for portability

## License

MIT
