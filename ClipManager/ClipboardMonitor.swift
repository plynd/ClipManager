import AppKit
import Combine

@MainActor
final class ClipboardMonitor: ObservableObject {

    @Published private(set) var history: [ClipboardItem] = []

    private let pasteboard = NSPasteboard.general
    private var lastChangeCount = NSPasteboard.general.changeCount
    private var timer: Timer?

    let historyLimit = 50

    func start() {
        guard timer == nil else { return }

        timer = Timer.scheduledTimer(
            withTimeInterval: 0.5,
            repeats: true
        ) { [weak self] _ in
            guard let self else { return }

            Task { @MainActor in
                self.checkClipboard()
            }
        }
    }

    private func checkClipboard() {
        guard pasteboard.changeCount != lastChangeCount else {
            return
        }

        lastChangeCount = pasteboard.changeCount

        let concealed = NSPasteboard.PasteboardType(
            "org.nspasteboard.ConcealedType"
        )

        guard pasteboard.types?.contains(concealed) != true else {
            return
        }

        guard let text = pasteboard.string(forType: .string),
              !text.isEmpty else {
            return
        }

        addItem(text)
    }

    private func addItem(_ text: String) {
        if let index = history.firstIndex(where: { $0.text == text }) {
            var item = history.remove(at: index)
            item.copiedAt = Date()
            history.insert(item, at: 0)
        } else {
            let item = ClipboardItem(
                id: UUID(),
                text: text,
                copiedAt: Date()
            )

            history.insert(item, at: 0)
        }

        if history.count > historyLimit {
            history.removeLast()
        }
    }

    func copy(_ item: ClipboardItem) -> Int? {
        pasteboard.clearContents()

        guard pasteboard.setString(item.text, forType: .string) else {
            return nil
        }

        lastChangeCount = pasteboard.changeCount
        return lastChangeCount
    }
}
