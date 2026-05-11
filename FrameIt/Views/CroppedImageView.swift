import SwiftUI

private enum ResizeCorner: CaseIterable, Identifiable {
    case topLeft, topRight, bottomLeft, bottomRight
    var id: Self { self }
}

struct CroppedImageView: View {
    @Binding var frameState: FrameState
    let previewWidth: CGFloat
    let previewHeight: CGFloat

    private var previewScale: CGFloat { previewWidth / frameState.canvasWidth }

    // MARK: - Drag / resize state (always for the selected layer)
    @State private var dragStartOffset: CGPoint? = nil
    @State private var resizeStartScale: CGFloat = 1.0
    @State private var resizeStartRect: CGRect = .zero

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(frameState.layers.enumerated()), id: \.element.id) { index, layer in
                let rect = imageRect(for: layer)
                let isSelected = index == frameState.clampedSelectedIndex

                Image(nsImage: layer.image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: rect.width, height: rect.height)
                    .clipped()
                    .position(x: rect.midX, y: rect.midY)
                    .onTapGesture {
                        frameState.selectedLayerIndex = index
                    }
                    .gesture(isSelected ? dragGesture(layerIndex: index) : nil)

                if isSelected {
                    ForEach(ResizeCorner.allCases) { corner in
                        resizeHandle(corner: corner, rect: rect, layerIndex: index)
                    }
                }
            }
        }
        .frame(width: previewWidth, height: previewHeight)
        .clipped()
    }

    // MARK: - Layout

    private func imageRect(for layer: ImageLayer) -> CGRect {
        let ps = previewScale
        let padding = frameState.paddingPixels

        let availW = previewWidth  - (padding.leading + padding.trailing) * ps
        let availH = previewHeight - (padding.top    + padding.bottom)    * ps

        let imgAR   = layer.image.size.width / layer.image.size.height
        let availAR = availW / availH

        var baseW, baseH: CGFloat
        if imgAR > availAR {
            baseW = availW; baseH = baseW / imgAR
        } else {
            baseH = availH; baseW = baseH * imgAR
        }
        baseW *= layer.scale
        baseH *= layer.scale

        let x = padding.leading * ps + (availW - baseW) / 2 + layer.offset.x * ps
        let y = padding.top     * ps + (availH - baseH) / 2 + layer.offset.y * ps

        return CGRect(x: x, y: y, width: baseW, height: baseH)
    }

    // MARK: - Drag

    private func dragGesture(layerIndex: Int) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if dragStartOffset == nil {
                    dragStartOffset = frameState.layers[layerIndex].offset
                }
                let ps = previewScale
                frameState.layers[layerIndex].offset = CGPoint(
                    x: dragStartOffset!.x + value.translation.width  / ps,
                    y: dragStartOffset!.y + value.translation.height / ps
                )
            }
            .onEnded { _ in dragStartOffset = nil }
    }

    // MARK: - Resize handles

    @ViewBuilder
    private func resizeHandle(corner: ResizeCorner, rect: CGRect, layerIndex: Int) -> some View {
        let pos = handlePos(corner, in: rect)

        Circle()
            .fill(Color.white)
            .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: 1.5))
            .frame(width: 12, height: 12)
            .position(x: pos.x, y: pos.y)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if resizeStartRect == .zero {
                            resizeStartScale = frameState.layers[layerIndex].scale
                            resizeStartRect  = rect
                        }
                        let center    = CGPoint(x: resizeStartRect.midX, y: resizeStartRect.midY)
                        let startH    = handlePos(corner, in: resizeStartRect)
                        let currentH  = CGPoint(x: startH.x + value.translation.width,
                                                y: startH.y + value.translation.height)
                        let startDist = hypot(startH.x   - center.x, startH.y   - center.y)
                        let curDist   = hypot(currentH.x - center.x, currentH.y - center.y)
                        guard startDist > 0 else { return }
                        frameState.layers[layerIndex].scale = max(0.05, resizeStartScale * curDist / startDist)
                    }
                    .onEnded { _ in resizeStartRect = .zero }
            )
    }

    private func handlePos(_ corner: ResizeCorner, in rect: CGRect) -> CGPoint {
        switch corner {
        case .topLeft:     return CGPoint(x: rect.minX, y: rect.minY)
        case .topRight:    return CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeft:  return CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }
}
