# FrameIt Architecture

## Overview

FrameIt is a SwiftUI-based macOS application for framing and exporting images with customizable canvas sizes, padding, backgrounds, and precise crop control.

## State Management

### FrameState Struct

The entire app state is contained in a single `FrameState` struct (Models/FrameState.swift):

```swift
struct FrameState {
    var sourceImage: NSImage?                    // Loaded image
    var canvasWidth: CGFloat = 1200              // Canvas dimensions
    var canvasHeight: CGFloat = 675
    var aspectRatioPreset: AspectRatioPreset    // 16:9, 4:3, 1:1, Custom, etc.
    var cropRect: CGRect                         // Normalized coords (0...1)
    var paddingPixels: EdgeInsets                // Padding for each side
    var paddingLinked: Bool = true               // Link sides toggle
    var imageOffset: CGPoint                     // Image position offset (px)
    var backgroundColor: Color                   // Canvas background
    var gradientEndColor: Color?                 // For gradient mode
    var gradientDirection: GradientDirection     // Gradient angle
    var backgroundMode: BackgroundMode           // solid/gradient/transparent
    var cropMode: Bool                           // Is crop mode active
}
```

**Design Decision**: Single state struct allows:
- Easy state passing through view hierarchy
- Simple state reset (create new FrameState())
- Predictable data flow

## View Hierarchy

```
ContentView
├── DragDropZone (when no image)
└── Main Canvas View (when image loaded)
    ├── CanvasPreview (left side - large preview)
    │   ├── CroppedImageView
    │   │   ├── Image rendering
    │   │   └── CropOverlay (visible in crop mode)
    │   └── Background rendering
    │
    └── Control Panels (right sidebar)
        ├── CanvasSizingPanel
        ├── CropPanel
        ├── PaddingPanel
        ├── BackgroundPanel
        ├── PositioningPanel
        └── ExportPanel
```

## Coordinate Systems

### Normalized Crop Coordinates (0...1)

The crop rectangle is stored as normalized coordinates relative to the source image:
- `cropRect.minX`: 0 = left edge, 1 = right edge
- `cropRect.minY`: 0 = top edge, 1 = bottom edge
- `cropRect.width/height`: 0 = invisible, 1 = full dimension

**Why**: Allows crop data to remain valid when image is resized or source image changes.

### Canvas Coordinates (pixels)

Canvas dimensions are in pixels:
- `canvasWidth` / `canvasHeight`: Final output dimensions
- `paddingPixels`: Spacing around image (in pixels)
- `imageOffset`: Image position adjustment (in pixels)

### Preview Coordinates (scaled)

The preview canvas is scaled down for display:
- Maintains 16:9 (or custom) aspect ratio
- Fits within available screen space
- Translations between preview and canvas coords done in views

## Key Components

### DragDropZone (Views/DragDropZone.swift)

Shows when no image is loaded. Handles:
- Drag & drop from Finder
- File picker dialog
- Clipboard pasting
- Accepts: TIFF, PNG, file URLs

### CanvasPreview (Views/CanvasPreview.swift)

Renders the final framed result:
- Calculates preview size from canvas aspect ratio
- Renders background (solid, gradient, or checkerboard)
- Delegates image rendering to CroppedImageView
- Detects image dragging (when not in crop mode)

### CropOverlay (Views/CropOverlay.swift)

Visible when crop mode is active:
- Shows dimmed overlay outside crop area
- Displays 4 draggable corner handles
- Shows live dimension display
- Handles drag gestures to resize crop

### Panels (Views/Panels/)

Control panels for each feature:
- **CanvasSizingPanel**: Aspect ratio presets + custom dimensions
- **CropPanel**: Toggle crop mode, display dimensions
- **PaddingPanel**: Presets + individual sliders + link toggle
- **BackgroundPanel**: Color picker, gradient controls, transparent mode
- **PositioningPanel**: Image offset display, reset button
- **ExportPanel**: Format selection, quality controls, export buttons

## Services

### ImageExporter (Services/ImageExporter.swift)

Handles PNG and JPG export:

1. **renderCanvas()**: Creates NSBitmapImageRep of canvas
   - Draws background first
   - Draws image on top
   - Applies crop, offset, and padding

2. **exportPNG()**: Saves as lossless PNG
   - Uses `NSBitmapImageRep.representation(using: .png)`

3. **exportJPG()**: Saves as JPG with quality control
   - Uses `NSBitmapImageRep.representation(using: .jpeg, properties:)`
   - Quality slider maps to compressionFactor (0...1)

### HTMLExporter (Services/HTMLExporter.swift)

Generates self-contained HTML:

1. **generateHTML()**: Creates complete HTML document
   - Fixed canvas dimensions (no responsive scaling in MVP)
   - Linear gradient or solid background CSS
   - Base64-encoded PNG image
   - Minimal styling for copy-paste readiness

2. **generateBase64Image()**: Renders canvas and encodes
   - Same rendering pipeline as PNG export
   - Returns base64 string for embedding

## Key Design Decisions

### 1. Normalized Crop Coordinates
- **Pro**: Works with images of any size; crop data is portable
- **Con**: Requires coordinate conversion for display/interaction
- **Why**: Enables robust crop data that survives image resizing

### 2. Single Canvas Rendering Function
- Both export and preview use same rendering pipeline (renderCanvas)
- **Pro**: WYSIWYG - preview matches export
- **Con**: NSGraphicsContext rendering is less flexible than SwiftUI
- **Why**: Pixel-perfect output control for web-optimized exports

### 3. No Document Persistence (MVP)
- Single-window utility, state resets on app close
- **Pro**: Simplified scope, no file format to maintain
- **Con**: Users lose settings when closing app
- **Why**: Faster MVP, can add later with minimal refactoring

### 4. Immediate Visual Feedback
- All controls update preview in real-time
- **Pro**: Responsive, designer-friendly feel
- **Con**: Rendering performance (mitigated by small preview size)
- **Why**: Core interaction expectation for framing tool

### 5. Modular Control Panels
- Each feature in separate View with own logic
- Bound to shared @State via $binding
- **Pro**: Easy to add/remove features, testable components
- **Con**: More boilerplate than monolithic approach
- **Why**: Maintainability and feature isolation

## Future Enhancements

### Phase 2 Features
1. **Undo/Redo**: Use `UndoManager` in state mutations
2. **WebP Export**: Add libwebp via CocoaPods or static framework
3. **Preset Saving**: Codable + UserDefaults for quick recall
4. **Aspect Ratio Lock**: Option to maintain ratio while resizing
5. **Filter Effects**: Saturation, brightness, blur on source image

### Performance Optimizations
1. Cache canvas rendering for drag operations
2. Use `CALayer` for crop overlay (more efficient than SwiftUI)
3. Throttle preview updates while dragging
4. Load images asynchronously

### UI Enhancements
1. Keyboard shortcuts (⌘E for export, ⌘Z for undo)
2. Recent presets / recent images
3. Drag to reorder crop handles
4. Crop aspect ratio lock option
5. Custom gradient stops

## Testing Strategy

### Manual Testing Checklist
- [x] Image loading (file, drag-drop, paste)
- [x] Canvas sizing (all presets + custom)
- [x] Crop mode (drag handles, reset, dimensions)
- [x] Padding (presets, sliders, linking)
- [x] Backgrounds (all 3 modes, gradients)
- [x] Image positioning (drag, reset)
- [x] Export (PNG, JPG quality, HTML)
- [ ] Edge cases (very small/large images, extreme padding)

### Edge Cases to Test
- Aspect ratio < 1:1 (portrait canvas)
- Canvas dimensions > 4000px
- Image offset constraints
- Crop rect at edges (should allow full crop)
- Padding > 50% of canvas
- Very small source images (< 100px)

## Performance Considerations

### Current Bottlenecks
1. Full canvas rendering on every state change
   - Mitigated by small preview size (typically 600×338px)
   - Could optimize with caching/throttling

2. Large image loading
   - NSImage loads full resolution into memory
   - Could add image downsampling for very large sources

### Recommendations
- Profile with Instruments before adding optimizations
- Measure actual user impact before optimizing
- Keep rendering logic simple and correct first

## Code Style

- Swift naming conventions (camelCase for variables, PascalCase for types)
- No comments except for non-obvious logic
- Prefer value semantics where possible
- Keep views focused (< 200 lines each)

## Dependencies

- SwiftUI (system)
- AppKit (for NSImage, NSSavePanel, etc.)
- Foundation (for CoreGraphics)
- No external package dependencies (pure Swift + system frameworks)

This keeps the app lightweight and maintainable without external version management.
