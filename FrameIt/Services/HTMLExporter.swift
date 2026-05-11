import Foundation
import AppKit
import SwiftUI

struct HTMLExporter {
    // Generates a lightweight HTML/CSS snippet. Images are referenced by filename
    // (layer-1.png, layer-2.png, …) so the user exports those separately.
    static func generateHTML(frameState: FrameState) -> String {
        let w = Int(frameState.canvasWidth)
        let h = Int(frameState.canvasHeight)
        let radius = Int(frameState.frameCornerRadius)
        let background = backgroundCSS(frameState)
        let layerStyles = frameState.layers.enumerated().map { (i, layer) in
            layerCSS(index: i + 1, layer: layer, frameState: frameState)
        }.joined(separator: "\n\n")
        let imgTags = frameState.layers.enumerated().map { (i, _) in
            "    <img class=\"layer-\(i + 1)\" src=\"layer-\(i + 1).png\" alt=\"\">"
        }.joined(separator: "\n")

        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="UTF-8">
          <title>Framed Image</title>
          <style>
            .frame {
              position: relative;
              width: \(w)px;
              height: \(h)px;
              \(background)
              border-radius: \(radius)px;
              overflow: hidden;
              box-sizing: border-box;
            }

            .frame img {
              position: absolute;
              object-fit: contain;
            }

        \(layerStyles)
          </style>
        </head>
        <body>
          <div class="frame">
        \(imgTags)
          </div>
        </body>
        </html>
        """
    }

    // MARK: - CSS helpers

    private static func backgroundCSS(_ frameState: FrameState) -> String {
        switch frameState.backgroundMode {
        case .solid:
            return "background: \(hex(frameState.backgroundColor));"
        case .gradient:
            let start = hex(frameState.backgroundColor)
            let end   = hex(frameState.gradientEndColor ?? frameState.backgroundColor)
            let dir   = switch frameState.gradientDirection {
            case .horizontal: "to right"
            case .vertical:   "to bottom"
            case .diagonal:   "135deg"
            }
            return "background: linear-gradient(\(dir), \(start), \(end));"
        case .transparent:
            return "background: transparent;"
        }
    }

    // Computes the CSS position for a layer using the same top-left math as the SwiftUI preview.
    private static func layerCSS(index: Int, layer: ImageLayer, frameState: FrameState) -> String {
        let padding = frameState.paddingPixels
        let w = frameState.canvasWidth
        let h = frameState.canvasHeight

        let availW = w - padding.leading  - padding.trailing
        let availH = h - padding.top      - padding.bottom

        let imgAR   = layer.image.size.width / layer.image.size.height
        let availAR = availW / availH

        var dispW, dispH: CGFloat
        if imgAR > availAR { dispW = availW; dispH = dispW / imgAR }
        else               { dispH = availH; dispW = dispH * imgAR }
        dispW *= layer.scale; dispH *= layer.scale

        let left = padding.leading + (availW - dispW) / 2 + layer.offset.x
        let top  = padding.top     + (availH - dispH) / 2 + layer.offset.y

        return """
            .layer-\(index) {
              width: \(Int(dispW))px;
              height: \(Int(dispH))px;
              left: \(Int(left))px;
              top: \(Int(top))px;
            }
        """
    }

    private static func hex(_ color: Color) -> String {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? NSColor(color)
        let r = Int(ns.redComponent   * 255)
        let g = Int(ns.greenComponent * 255)
        let b = Int(ns.blueComponent  * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
