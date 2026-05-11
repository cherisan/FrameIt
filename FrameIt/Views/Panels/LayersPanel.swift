import SwiftUI

struct LayersPanel: View {
    @Binding var frameState: FrameState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Layers")
                .font(.headline)

            if frameState.layers.isEmpty {
                Text("No layers yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                // Show layers top-to-bottom (highest index = top of stack = first in list)
                ForEach(Array(frameState.layers.indices.reversed()), id: \.self) { index in
                    layerRow(index)
                }
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }

    @ViewBuilder
    private func layerRow(_ index: Int) -> some View {
        let isSelected = index == frameState.clampedSelectedIndex
        let layer = frameState.layers[index]

        HStack(spacing: 8) {
            // Thumbnail
            Image(nsImage: layer.image)
                .resizable()
                .scaledToFill()
                .frame(width: 36, height: 28)
                .clipped()
                .cornerRadius(4)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                )

            Text("Layer \(index + 1)")
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .primary : .secondary)

            Spacer()

            // Move up (toward top of stack = higher index)
            Button(action: { moveUp(index) }) {
                Image(systemName: "chevron.up")
            }
            .buttonStyle(.plain)
            .disabled(index == frameState.layers.count - 1)
            .help("Move layer up")

            // Move down (toward bottom of stack = lower index)
            Button(action: { moveDown(index) }) {
                Image(systemName: "chevron.down")
            }
            .buttonStyle(.plain)
            .disabled(index == 0)
            .help("Move layer down")

            // Delete
            Button(action: { deleteLayer(index) }) {
                Image(systemName: "trash")
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
            .help("Remove layer")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
        .cornerRadius(6)
        .contentShape(Rectangle())
        .onTapGesture {
            frameState.selectedLayerIndex = index
        }
    }

    // MARK: - Actions

    private func moveUp(_ index: Int) {
        guard index < frameState.layers.count - 1 else { return }
        frameState.layers.swapAt(index, index + 1)
        if frameState.selectedLayerIndex == index {
            frameState.selectedLayerIndex = index + 1
        } else if frameState.selectedLayerIndex == index + 1 {
            frameState.selectedLayerIndex = index
        }
    }

    private func moveDown(_ index: Int) {
        guard index > 0 else { return }
        frameState.layers.swapAt(index, index - 1)
        if frameState.selectedLayerIndex == index {
            frameState.selectedLayerIndex = index - 1
        } else if frameState.selectedLayerIndex == index - 1 {
            frameState.selectedLayerIndex = index
        }
    }

    private func deleteLayer(_ index: Int) {
        frameState.layers.remove(at: index)
        if frameState.layers.isEmpty {
            frameState.selectedLayerIndex = 0
        } else {
            frameState.selectedLayerIndex = min(frameState.selectedLayerIndex, frameState.layers.count - 1)
        }
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    return LayersPanel(frameState: $frameState).padding()
}
