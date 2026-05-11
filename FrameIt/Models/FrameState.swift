import SwiftUI

struct ImageLayer: Identifiable {
    let id = UUID()
    var image: NSImage
    var offset: CGPoint = .zero
    var scale: CGFloat = 1.0
}

struct FrameState {
    var layers: [ImageLayer] = []
    var selectedLayerIndex: Int = 0

    var canvasWidth: CGFloat = 1200
    var canvasHeight: CGFloat = 675
    var aspectRatioPreset: AspectRatioPreset = .preset16_9

    var paddingPixels: EdgeInsets = EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20)
    var paddingLinked: Bool = true

    var backgroundColor: Color = .white
    var gradientEndColor: Color? = nil
    var gradientDirection: GradientDirection = .horizontal
    var backgroundMode: BackgroundMode = .solid

    var frameCornerRadius: CGFloat = 0

    var clampedSelectedIndex: Int {
        guard !layers.isEmpty else { return 0 }
        return min(selectedLayerIndex, layers.count - 1)
    }
}

enum AspectRatioPreset: String, CaseIterable {
    case preset16_9 = "16:9"
    case preset4_3 = "4:3"
    case preset1_1 = "1:1 (Square)"
    case presetInstagram = "Instagram"
    case presetSquare = "Square"
    case custom = "Custom"

    func dimensions(width: CGFloat? = nil) -> (width: CGFloat, height: CGFloat) {
        switch self {
        case .preset16_9:
            let w = width ?? 1200
            return (w, w * 9 / 16)
        case .preset4_3:
            let w = width ?? 1200
            return (w, w * 3 / 4)
        case .preset1_1, .presetSquare:
            let w = width ?? 1000
            return (w, w)
        case .presetInstagram:
            return (1080, 1080)
        case .custom:
            return (width ?? 1200, 675)
        }
    }
}

enum BackgroundMode: String, CaseIterable {
    case solid = "Solid"
    case gradient = "Gradient"
    case transparent = "Transparent"
}

enum GradientDirection: String, CaseIterable {
    case horizontal = "Horizontal"
    case vertical = "Vertical"
    case diagonal = "Diagonal"
}
