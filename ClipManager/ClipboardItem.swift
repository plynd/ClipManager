import Foundation

struct ClipboardItem: Identifiable, Codable {
    let id: UUID
    let text: String
    var copiedAt: Date
}
