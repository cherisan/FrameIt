import AppKit
import CoreGraphics
import SwiftUI

struct ImageExporter {
    static func exportPNG(frameState: FrameState, to url: URL) {
        guard let image = renderCanvas(frameState: frameState) else { return }
        if let tiffData = image.tiffRepresentation,
           let bitmapImage = NSBitmapImageRep(data: tiffData),
           let pngData = bitmapImage.representation(using: .png, properties: [:]) {
            try? pngData.write(to: url)
        }
    }

    static func exportJPG(frameState: FrameState, quality: Double, to url: URL) {
        guard let image = renderCanvas(frameState: frameState) else { return }
        if let tiffData = image.tiffRepresentation,
           let bitmapImage = NSBitmapImageRep(data: tiffData),
           let jpgData = bitmapImage.representation(using: .jpeg, properties: [.compressionFactor: quality]) {
            try? jpgData.write(to: url)
        }
    }

    // Renders at 2x pixel density so exported images are sharp.
    static func renderCanvas(frameState: FrameState, exportScale: CGFloat = 2.0) -> NSImage? {
        guard !frameState.layers.isEmpty else { return nil }

        let pixelWidth  = Int(frameState.canvasWidth  * exportScale)
        let pixelHeight = Int(frameState.canvasHeight * exportScale)

        // Scale all canvas-space values so the drawing math stays identical.
        var s = frameState
        s.canvasWidth  *= exportScale
        s.canvasHeight *= exportScale
        s.paddingPixels = EdgeInsets(
            top:      frameState.paddingPixels.top      * exportScale,
            leading:  frameState.paddingPixels.leading  * exportScale,
            bottom:   frameState.paddingPixels.bottom   * exportScale,
            trailing: frameState.paddingPixels.trailing * exportScale
        )
        s.layers = frameState.layers.map { layer in
            var l = layer
            l.offset = CGPoint(x: layer.offset.x * exportScale, y: layer.offset.y * exportScale)
            return l
        }

        guard let bitmapRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: pixelWidth * 4,
            bitsPerPixel: 32
        ) else { return nil }

        let ctx = NSGraphicsContext(bitmapImageRep: bitmapRep)
        NSGraphicsContext.current = ctx

        let canvasRect = NSRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight)

        // Clip to rounded rect if corner radius is set.
        let scaledRadius = s.frameCornerRadius * exportScale
        if scaledRadius > 0 {
            NSBezierPath(roundedRect: canvasRect, xRadius: scaledRadius, yRadius: scaledRadius).setClip()
        }

        drawBackground(frameState: s, rect: canvasRect)

        for layer in s.layers {
            let imageRect = calculateImageRect(
                offset: layer.offset,
                scale: layer.scale,
                sourceImageSize: layer.image.size,
                canvasRect: canvasRect,
                padding: s.paddingPixels
            )
            layer.image.draw(in: imageRect)
        }

        NSGraphicsContext.current = nil

        let result = NSImage(size: NSSize(width: pixelWidth, height: pixelHeight))
        result.addRepresentation(bitmapRep)
        return result
    }

    // MARK: - Drawing helpers

    private static func drawBackground(frameState: FrameState, rect: NSRect) {
        switch frameState.backgroundMode {
        case .solid:
            NSColor(frameState.backgroundColor).setFill()
            NSBezierPath(rect: rect).fill()

        case .gradient:
            let gradient = NSGradient(colors: [
                NSColor(frameState.backgroundColor),
                NSColor(frameState.gradientEndColor ?? frameState.backgroundColor)
            ])
            gradient?.draw(from: gradientStartPoint(frameState.gradientDirection, in: rect),
                           to:   gradientEndPoint(frameState.gradientDirection, in: rect),
                           options: [])

        case .transparent:
            NSColor.clear.setFill()
            NSBezierPath(rect: rect).fill()
        }
    }

    // Returns the image rect in AppKit coordinates (origin = bottom-left).
    // Mirrors CroppedImageView.imageRect(for:) but flips y to match AppKit's bottom-left origin.
    static func calculateImageRect(
        offset: CGPoint,
        scale: CGFloat,
        sourceImageSize: NSSize,
        canvasRect: NSRect,
        padding: EdgeInsets
    ) -> NSRect {
        let availW = canvasRect.width  - padding.leading  - padding.trailing
        let availH = canvasRect.height - padding.top      - padding.bottom

        let imgAR   = sourceImageSize.width / sourceImageSize.height
        let availAR = availW / availH

        var dispW, dispH: CGFloat
        if imgAR > availAR { dispW = availW; dispH = dispW / imgAR }
        else               { dispH = availH; dispW = dispH * imgAR }
        dispW *= scale; dispH *= scale

        let x = canvasRect.minX + padding.leading + (availW - dispW) / 2 + offset.x
        // AppKit y=0 is bottom; "top padding" in screen terms becomes padding.bottom here.
        // Dragging down (positive offset.y in SwiftUI) lowers y in bottom-left space.
        let y = canvasRect.minY + padding.bottom  + (availH - dispH) / 2 - offset.y

        return NSRect(x: x, y: y, width: dispW, height: dispH)
    }

    private static func gradientStartPoint(_ direction: GradientDirection, in rect: NSRect) -> NSPoint {
        switch direction {
        case .horizontal: return NSPoint(x: rect.minX, y: rect.midY)
        case .vertical:   return NSPoint(x: rect.midX, y: rect.maxY)
        case .diagonal:   return NSPoint(x: rect.minX, y: rect.maxY)
        }
    }

    private static func gradientEndPoint(_ direction: GradientDirection, in rect: NSRect) -> NSPoint {
        switch direction {
        case .horizontal: return NSPoint(x: rect.maxX, y: rect.midY)
        case .vertical:   return NSPoint(x: rect.midX, y: rect.minY)
        case .diagonal:   return NSPoint(x: rect.maxX, y: rect.minY)
        }
    }
}
