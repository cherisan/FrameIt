import SwiftUI

struct PaddingPanel: View {
    @Binding var frameState: FrameState
    let presets: [(String, Double)] = [("None", 0), ("Small", 0.05), ("Medium", 0.10), ("Large", 0.15)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Padding")
                    .font(.headline)
                Spacer()
                Toggle("Link", isOn: $frameState.paddingLinked)
                    .help("When on, adjusting one side affects all sides equally")
            }

            HStack(spacing: 8) {
                ForEach(presets, id: \.0) { name, pct in
                    Button(action: { applyPreset(pct) }) {
                        Text(name).font(.caption).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }

            paddingRow(label: "Top", value: $frameState.paddingPixels.top,
                       pct: Int(frameState.paddingPixels.top / frameState.canvasHeight * 100))
            paddingRow(label: "Right", value: $frameState.paddingPixels.trailing,
                       pct: Int(frameState.paddingPixels.trailing / frameState.canvasWidth * 100))
            paddingRow(label: "Bottom", value: $frameState.paddingPixels.bottom,
                       pct: Int(frameState.paddingPixels.bottom / frameState.canvasHeight * 100))
            paddingRow(label: "Left", value: $frameState.paddingPixels.leading,
                       pct: Int(frameState.paddingPixels.leading / frameState.canvasWidth * 100))
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }

    @ViewBuilder
    private func paddingRow(label: String, value: Binding<CGFloat>, pct: Int) -> some View {
        HStack {
            Text(label).frame(width: 40, alignment: .leading)
            Slider(value: linkedBinding(value), in: 0...300)
            Text("\(Int(value.wrappedValue))px")
                .frame(width: 48, alignment: .trailing)
                .font(.caption.monospacedDigit())
            Text("(\(pct)%)")
                .frame(width: 38, alignment: .trailing)
                .font(.caption.monospacedDigit())
                .foregroundColor(.secondary)
        }
    }

    private func linkedBinding(_ base: Binding<CGFloat>) -> Binding<CGFloat> {
        Binding(
            get: { base.wrappedValue },
            set: { v in
                if frameState.paddingLinked {
                    frameState.paddingPixels = EdgeInsets(top: v, leading: v, bottom: v, trailing: v)
                } else {
                    base.wrappedValue = v
                }
            }
        )
    }

    private func applyPreset(_ pct: Double) {
        let h = frameState.canvasHeight * pct
        let w = frameState.canvasWidth * pct
        frameState.paddingPixels = EdgeInsets(top: h, leading: w, bottom: h, trailing: w)
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    PaddingPanel(frameState: $frameState).padding()
}
