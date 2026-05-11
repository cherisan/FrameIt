import SwiftUI

struct CanvasSizingPanel: View {
    @Binding var frameState: FrameState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Canvas Size")
                .font(.headline)

            Picker("Aspect Ratio", selection: $frameState.aspectRatioPreset) {
                ForEach(AspectRatioPreset.allCases, id: \.self) { preset in
                    Text(preset.rawValue).tag(preset)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: frameState.aspectRatioPreset) { _, preset in
                if preset != .custom {
                    let dims = preset.dimensions(width: frameState.canvasWidth)
                    frameState.canvasHeight = dims.height
                }
            }

            HStack {
                Text("Width")
                    .frame(width: 50, alignment: .leading)
                TextField("Width", value: $frameState.canvasWidth, formatter: NumberFormatter.pixelFormatter)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: frameState.canvasWidth) { _, newWidth in
                        if frameState.aspectRatioPreset != .custom {
                            let dims = frameState.aspectRatioPreset.dimensions(width: newWidth)
                            frameState.canvasHeight = dims.height
                        }
                    }
                Text("px")
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Height")
                    .frame(width: 50, alignment: .leading)
                if frameState.aspectRatioPreset == .custom {
                    TextField("Height", value: $frameState.canvasHeight, formatter: NumberFormatter.pixelFormatter)
                        .textFieldStyle(.roundedBorder)
                } else {
                    Text("\(Int(frameState.canvasHeight)) px")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("px")
                    .foregroundColor(.secondary)
            }

            Text("\(Int(frameState.canvasWidth)) × \(Int(frameState.canvasHeight))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

extension NumberFormatter {
    static let pixelFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        f.minimum = 1
        f.maximum = 8000
        return f
    }()
}

#Preview {
    @Previewable @State var frameState = FrameState()
    CanvasSizingPanel(frameState: $frameState)
        .padding()
}
