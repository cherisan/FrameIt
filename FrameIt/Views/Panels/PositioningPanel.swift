import SwiftUI

struct PositioningPanel: View {
    @Binding var frameState: FrameState

    private var selectedIndex: Int { frameState.clampedSelectedIndex }
    private var hasLayer: Bool { !frameState.layers.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Positioning")
                .font(.headline)

            if hasLayer {
                let layer = frameState.layers[selectedIndex]

                HStack {
                    Text("Offset").frame(width: 50, alignment: .leading)
                    Text("x: \(Int(layer.offset.x))px, y: \(Int(layer.offset.y))px")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)
                    Spacer()
                }

                HStack {
                    Text("Scale").frame(width: 50, alignment: .leading)
                    Text(String(format: "%.0f%%", layer.scale * 100))
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)
                    Spacer()
                }

                HStack(spacing: 8) {
                    Button(action: {
                        frameState.layers[selectedIndex].offset = .zero
                    }) {
                        Label("Reset Position", systemImage: "location.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(action: {
                        frameState.layers[selectedIndex].scale = 1.0
                    }) {
                        Label("Reset Scale", systemImage: "arrow.up.left.and.arrow.down.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Text("Tap a layer on the canvas to select it. Drag to move, drag corner handles to resize.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("No layers yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    return PositioningPanel(frameState: $frameState).padding()
}
