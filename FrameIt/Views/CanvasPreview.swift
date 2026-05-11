import SwiftUI
import UniformTypeIdentifiers

struct CanvasPreview: View {
    @Binding var frameState: FrameState
    @State private var isDropTargeted = false

    var canvasAspectRatio: CGFloat {
        frameState.canvasHeight > 0 ? frameState.canvasWidth / frameState.canvasHeight : 1
    }

    var body: some View {
        GeometryReader { geometry in
            let maxWidth  = geometry.size.width  - 32
            let maxHeight = geometry.size.height - 32
            let availableAspect = maxWidth / maxHeight

            let (previewWidth, previewHeight) = availableAspect > canvasAspectRatio
                ? (maxHeight * canvasAspectRatio, maxHeight)
                : (maxWidth,  maxWidth / canvasAspectRatio)

            let cornerRadius = frameState.frameCornerRadius * (previewWidth / frameState.canvasWidth)

            ZStack {
                backgroundView

                if !frameState.layers.isEmpty {
                    CroppedImageView(
                        frameState: $frameState,
                        previewWidth: previewWidth,
                        previewHeight: previewHeight
                    )
                }

                if isDropTargeted {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                }
            }
            .frame(width: previewWidth, height: previewHeight)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
            .onDrop(of: [.fileURL, .tiff, .png, .jpeg], isTargeted: $isDropTargeted, perform: handleDrop)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Background

    @ViewBuilder
    private var backgroundView: some View {
        switch frameState.backgroundMode {
        case .solid:
            frameState.backgroundColor

        case .gradient:
            LinearGradient(
                gradient: Gradient(colors: [
                    frameState.backgroundColor,
                    frameState.gradientEndColor ?? frameState.backgroundColor
                ]),
                startPoint: gradientStartPoint,
                endPoint: gradientEndPoint
            )

        case .transparent:
            checkerboardView
        }
    }

    private var gradientStartPoint: UnitPoint {
        switch frameState.gradientDirection {
        case .horizontal: return .leading
        case .vertical:   return .top
        case .diagonal:   return .topLeading
        }
    }

    private var gradientEndPoint: UnitPoint {
        switch frameState.gradientDirection {
        case .horizontal: return .trailing
        case .vertical:   return .bottom
        case .diagonal:   return .bottomTrailing
        }
    }

    private var checkerboardView: some View {
        Canvas { context, size in
            let sq: CGFloat = 16
            let cols = Int(size.width  / sq) + 1
            let rows = Int(size.height / sq) + 1
            let colors: [Color] = [.white, Color(white: 0.82)]
            for row in 0..<rows {
                for col in 0..<cols {
                    let rect = CGRect(x: CGFloat(col) * sq, y: CGFloat(row) * sq, width: sq, height: sq)
                    context.fill(Path(rect), with: .color(colors[(row + col) % 2]))
                }
            }
        }
    }

    // MARK: - Drop additional images onto canvas

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            if provider.canLoadObject(ofClass: NSImage.self) {
                provider.loadObject(ofClass: NSImage.self) { obj, _ in
                    if let image = obj as? NSImage {
                        DispatchQueue.main.async { appendLayer(image: image) }
                    }
                }
                return true
            }
            if provider.hasItemConformingToTypeIdentifier("public.file-url") {
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                    if let url = item as? URL, let image = NSImage(contentsOf: url) {
                        DispatchQueue.main.async { appendLayer(image: image) }
                    }
                }
                return true
            }
        }
        return false
    }

    private func appendLayer(image: NSImage) {
        frameState.layers.append(ImageLayer(image: image))
        frameState.selectedLayerIndex = frameState.layers.count - 1
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    CanvasPreview(frameState: $frameState)
}
