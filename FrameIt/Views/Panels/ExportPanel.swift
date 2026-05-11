import SwiftUI
import UniformTypeIdentifiers

struct ExportPanel: View {
    @Binding var frameState: FrameState
    @State private var selectedFormat = "PNG"
    @State private var jpgQuality = 82.0
    @State private var showingFilePicker = false
    @State private var htmlCopied = false

    let formats = ["PNG", "JPG", "HTML"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export")
                .font(.headline)

            Picker("Format", selection: $selectedFormat) {
                ForEach(formats, id: \.self) { format in
                    Text(format).tag(format)
                }
            }
            .pickerStyle(.segmented)

            switch selectedFormat {
            case "PNG":
                pngExportView

            case "JPG":
                jpgExportView

            case "HTML":
                htmlExportView

            default:
                EmptyView()
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }

    private var pngExportView: some View {
        VStack(spacing: 12) {
            Text("Lossless PNG export optimized for web")
                .font(.caption)
                .foregroundColor(.secondary)

            Button(action: exportPNG) {
                Label("Save PNG", systemImage: "arrow.down.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private var jpgExportView: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Quality")
                    Spacer()
                    Text("\(Int(jpgQuality))%")
                        .font(.caption.monospacedDigit())
                }

                Slider(value: $jpgQuality, in: 75...100)
                    .help("Higher quality = larger file size")

                Text("File size estimate: ~\(estimatedJPGSize)KB")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button(action: exportJPG) {
                Label("Save JPG", systemImage: "arrow.down.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private var htmlExportView: some View {
        VStack(spacing: 12) {
            Text("Self-contained HTML with base64-encoded image")
                .font(.caption)
                .foregroundColor(.secondary)

            Button(action: copyHTMLToClipboard) {
                Label(htmlCopied ? "Copied!" : "Copy HTML", systemImage: htmlCopied ? "checkmark" : "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            if htmlCopied {
                Text("HTML copied to clipboard!")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
    }

    private var estimatedJPGSize: String {
        let canvasArea = frameState.canvasWidth * frameState.canvasHeight
        let bytesPerPixel = 3.0
        let uncompressedSize = canvasArea * bytesPerPixel
        let compressionRatio = 1.0 - (jpgQuality / 100.0 * 0.5)
        let estimatedBytes = uncompressedSize * compressionRatio / 1024.0
        return String(format: "%.0f", estimatedBytes)
    }

    private func exportPNG() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "framed-image.png"

        if panel.runModal() == .OK, let url = panel.url {
            ImageExporter.exportPNG(frameState: frameState, to: url)
        }
    }

    private func exportJPG() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.jpeg]
        panel.nameFieldStringValue = "framed-image.jpg"

        if panel.runModal() == .OK, let url = panel.url {
            ImageExporter.exportJPG(frameState: frameState, quality: jpgQuality / 100.0, to: url)
        }
    }

    private func copyHTMLToClipboard() {
        let html = HTMLExporter.generateHTML(frameState: frameState)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(html, forType: .string)
        htmlCopied = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            htmlCopied = false
        }
    }
}

#Preview {
    @Previewable @State var frameState = FrameState()
    return ExportPanel(frameState: $frameState)
        .padding()
}
