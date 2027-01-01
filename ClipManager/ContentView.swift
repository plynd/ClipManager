import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var monitor: ClipboardMonitor
    let onSelect: (ClipboardItem) -> Void
    @StateObject private var access = PasteAccess()

    var body: some View {
        ClipboardPanel(
            history: monitor.history,
            historyLimit: monitor.historyLimit,
            ready: access.ready,
            trusted: access.trusted,
            onSelect: onSelect,
            onEnable: { access.refresh(prompt: true) },
            onQuit: { NSApp.terminate(nil) }
        )
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSPopover.didShowNotification
            )
        ) { _ in
            access.refresh()
        }
    }
}

private struct ClipboardPanel: View {
    let history: [ClipboardItem]
    let historyLimit: Int
    let ready: Bool
    let trusted: Bool
    let onSelect: (ClipboardItem) -> Void
    let onEnable: () -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ClipManager")
                    .font(.headline)

                Spacer()

                Text("\(history.count)/\(historyLimit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            if !ready {
                if trusted {
                    Text("Quit and reopen ClipManager to retry automatic paste.")
                        .font(.caption)
                } else {
                    Text("Allow Accessibility access to paste with ⌘V in the previous app.")
                        .font(.caption)

                    Button("Enable paste…") {
                        onEnable()
                    }
                }
            }
            
            if history.isEmpty {
                ContentUnavailableView(
                    "Clipboard is empty",
                    systemImage: "clipboard"
                )
                .frame(height: 300)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(history) { item in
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
                Text(ready ? "Click to paste" : "Click to copy")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Quit") {
                    onQuit()
                }
            }
        }
        .padding(16)
        .frame(width: 350)
    }
}

#if DEBUG
@MainActor
private func sample(
    ready: Bool,
    trusted: Bool,
    texts: [String] = []
) -> some View {
    ClipboardPanel(
        history: texts.enumerated().map { index, text in
            ClipboardItem(
                id: UUID(),
                text: text,
                copiedAt: Date().addingTimeInterval(
                    -60 * Double(index)
                )
            )
        },
        historyLimit: 50,
        ready: ready,
        trusted: trusted,
        onSelect: { _ in },
        onEnable: {},
        onQuit: {}
    )
}

#Preview("Нет доступа") {
    sample(ready: false, trusted: false)
}

#Preview("Требуется перезапуск") {
    sample(ready: false, trusted: true)
}

#Preview("Пустая история") {
    sample(ready: true, trusted: true)
}

#Preview("Заполненная история") {
    sample(
        ready: true,
        trusted: true,
        texts: [
            "Привет, мир!",
            "https://github.com/plynd/ClipManager",
            "Тестирование буфера обмена",
            "git switch dev",
            "Какой-нибудь длинный текст для проверки отображения нескольких строк в карточке."
        ]
    )
}
#endif
