import Foundation
import SwiftData

@Model
final class Chat {
    static let defaultTitle = "Новый чат"

    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Message.chat)
    var messages: [Message] = []

    init(title: String = Chat.defaultTitle, createdAt: Date = .now) {
        self.id = UUID()
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }

    /// Сообщения в хронологическом порядке (SwiftData не гарантирует порядок связи).
    var sortedMessages: [Message] {
        messages.sorted { $0.createdAt < $1.createdAt }
    }

    var lastMessage: Message? {
        messages.max { $0.createdAt < $1.createdAt }
    }

    var isEmpty: Bool { messages.isEmpty }
}
