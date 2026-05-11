import SwiftUI
import UniformTypeIdentifiers

struct DragDropZone: View {
    @State private var isHovering = false
    let onImageDrop: (NSImage) -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.down.doc")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                Text("Drop an image here")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("or drag from your files, clipboard, or browser")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Divider()
                .frame(maxWidth: 200)

            HStack(spacing: 12) {
                Button(action: openFilePicker) {
                    Label("Choose Image", systemImage: "folder.circle")
                }
                .help("Select an image file from your computer")

                Button(action: pasteFromClipboard) {
                    Label("Paste", systemImage: "doc.on.clipboard")
                }
                .help("Paste an image from your clipboard")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    style: StrokeStyle(
                        lineWidth: 2,
                        lineCap: .round,
                        lineJoin: .round,
                        dash: [8]
                    )
                )
                .foregroundColor(isHovering ? .accentColor : .secondary)
        )
        .onDrop(of: [.fileURL, .tiff, .png], isTargeted: $isHovering, perform: handleDrop)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            if provider.canLoadObject(ofClass: NSImage.self) {
                provider.loadObject(ofClass: NSImage.self) { image, _ in
                    if let image = image as? NSImage {
                        DispatchQueue.main.async {
                            onImageDrop(image)
                        }
                    }
                }
                return true
            }

            if provider.hasItemConformingToTypeIdentifier("public.file-url") {
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { url, _ in
                    if let url = url as? URL, let image = NSImage(contentsOf: url) {
                        DispatchQueue.main.async {
                            onImageDrop(image)
                        }
                    }
                }
                return true
            }
        }
        return false
    }

    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .gif, .tiff, .bmp]
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url, let image = NSImage(contentsOf: url) {
            onImageDrop(image)
        }
    }

    private func pasteFromClipboard() {
        let pasteboard = NSPasteboard.general
        if let image = NSImage(pasteboard: pasteboard) {
            onImageDrop(image)
        }
    }
}

#Preview {
    DragDropZone { _ in }
        .padding()
}
