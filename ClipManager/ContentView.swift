import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var monitor: ClipboardMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("ClipManager")
                .font(.headline)

            Divider()

            Text(monitor.latestText ?? "Clipboard is empty")
                .foregroundStyle(.secondary)
                .lineLimit(6)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
        .padding(16)
        .frame(width: 320)
    }
}

#Preview {
    ContentView(monitor: ClipboardMonitor())
}
