import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var monitor: ClipboardMonitor
    let onSelect: (ClipboardItem) -> Void
    @StateObject private var access = PasteAccess()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ClipManager")
                    .font(.headline)

                Spacer()

                Text("\(monitor.history.count)/\(monitor.historyLimit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            if !access.ready {
                if access.trusted {
                    Text("Quit and reopen ClipManager to retry automatic paste.")
                        .font(.caption)
                } else {
                    Text("Allow Accessibility access to paste with ⌘V in the previous app.")
                        .font(.caption)

                    Button("Enable paste…") {
                        access.refresh(prompt: true)
                    }
                }
            }
            
            if monitor.history.isEmpty {
                ContentUnavailableView(
                    "Clipboard is empty",
                    systemImage: "clipboard"
                )
                .frame(height: 300)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(monitor.history) { item in
                            Button {
                                onSelect(item)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(item.text)
                                        .lineLimit(4)

                                    Text(item.copiedAt, style: .relative)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(
                                    .quaternary,
                                    in: RoundedRectangle(cornerRadius: 8)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 300)
            }

            Divider()

            HStack {
                Text(access.ready ? "Click to paste" : "Click to copy")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding(16)
        .frame(width: 350)
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSPopover.didShowNotification
            )
        ) { _ in
            access.refresh()
        }
    }
}

#Preview {
    ContentView(
        monitor: ClipboardMonitor(),
        onSelect: { _ in }
    )
}
