import SwiftUI

struct ContentView: View {
    @State private var frameState = FrameState()

    var body: some View {
        if frameState.layers.isEmpty {
            DragDropZone { image in
                frameState.layers.append(ImageLayer(image: image))
                frameState.selectedLayerIndex = 0
            }
            .padding(40)
        } else {
            HStack(spacing: 20) {
                VStack(spacing: 0) {
                    CanvasPreview(frameState: $frameState)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .padding()
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 20) {
                            CanvasSizingPanel(frameState: $frameState)
                            LayersPanel(frameState: $frameState)
                            PaddingPanel(frameState: $frameState)
                            BackgroundPanel(frameState: $frameState)
                            PositioningPanel(frameState: $frameState)
                            ExportPanel(frameState: $frameState)
                        }
                        .padding()
                    }

                    HStack(spacing: 8) {
                        Button(action: addImage) {
                            Label("Add Image", systemImage: "plus.circle")
                        }
                        .help("Add another image layer")

                        Spacer()

                        Button(action: { frameState = FrameState() }) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Clear")
                        }
                        .help("Remove all images and reset settings")
                    }
                    .padding()
                    .background(Color(nsColor: .controlBackgroundColor))
                }
                .frame(maxWidth: 320)
                .background(Color(nsColor: .controlBackgroundColor))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func addImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .gif, .tiff, .bmp]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let image = NSImage(contentsOf: url) {
            frameState.layers.append(ImageLayer(image: image))
            frameState.selectedLayerIndex = frameState.layers.count - 1
        }
    }
}

#Preview {
    ContentView()
}
