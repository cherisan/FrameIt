import SwiftUI

struct BackgroundPanel: View {
    @Binding var frameState: FrameState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Background")
                .font(.headline)

            Picker("Type", selection: $frameState.backgroundMode) {
                ForEach(BackgroundMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            switch frameState.backgroundMode {
            case .solid:
                solidColorView
            case .gradient:
                gradientView
            case .transparent:
                Text("Transparent background (shown as checkerboard)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            cornerRadiusRow
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }

    // MARK: - Background type views

    private var solidColorView: some View {
        HStack {
            Text("Color").frame(width: 50, alignment: .leading)
            ColorPicker("", selection: $frameState.backgroundColor).labelsHidden()
            Spacer()
            Text(colorHex(frameState.backgroundColor))
                .font(.caption.monospacedDigit())
                .foregroundColor(.secondary)
        }
    }

    private var gradientView: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Start").frame(width: 50, alignment: .leading)
                ColorPicker("", selection: $frameState.backgroundColor).labelsHidden()
                Spacer()
                Text(colorHex(frameState.backgroundColor))
                    .font(.caption.monospacedDigit()).foregroundColor(.secondary)
            }
            HStack {
                Text("End").frame(width: 50, alignment: .leading)
                ColorPicker("", selection: Binding(
                    get: { frameState.gradientEndColor ?? frameState.backgroundColor },
                    set: { frameState.gradientEndColor = $0 }
                )).labelsHidden()
                Spacer()
                Text(colorHex(frameState.gradientEndColor ?? frameState.backgroundColor))
                    .font(.caption.monospacedDigit()).foregroundColor(.secondary)
            }
            Picker("Direction", selection: $frameState.gradientDirection) {
                ForEach(GradientDirection.allCases, id: \.self) { d in
                    Text(d.rawValue).tag(d)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - Corner radius

    private var cornerRadiusRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Corner Radius")
                Spacer()
                Text("\(Int(frameState.frameCornerRadius))px")
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            Slider(value: $frameState.frameCornerRadius, in: 0...200)
                .help("Rounds the corners of the frame")
        }
    }

    // MARK: - Helpers

    private func colorHex(_ color: Color) -> String {
        let ns = NSColor(color)
        guard let c = ns.cgColor.components, c.count >= 3 else { return "#FFFFFF" }
        return String(format: "#%02X%02X%02X", Int(c[0]*255), Int(c[1]*255), Int(c[2]*255))
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    return BackgroundPanel(frameState: $frameState).padding()
}
