import Foundation
import SwiftData

@Model
final class Message {
    enum Role: String, Codable, Sendable {
        case user
        case assistant
    }

    enum Status: String, Codable, Sendable {
        /// Ответ полностью получен (или это сообщение пользователя).
        case complete
        /// Ответ ещё генерируется.
        case streaming
        /// Пользователь нажал «Стоп».
        case stopped
        /// Генерация упала с ошибкой.
        case failed
    }

    var id: UUID
    var text: String
    var createdAt: Date
    // Перечисления храним строками: так проще миграции SwiftData.
    var roleRaw: String
    var statusRaw: String
    var errorMessage: String?
    /// Кто ответил: nil — Claude, "onDevice" — локальная модель Apple без сети.
    var sourceRaw: String?
    var chat: Chat?

    var isOnDevice: Bool {
        get { sourceRaw == Self.onDeviceSource }
        set { sourceRaw = newValue ? Self.onDeviceSource : nil }
    }

    private static let onDeviceSource = "onDevice"

    var role: Role {
        get { Role(rawValue: roleRaw) ?? .user }
        set { roleRaw = newValue.rawValue }
    }

    var status: Status {
        get { Status(rawValue: statusRaw) ?? .complete }
        set { statusRaw = newValue.rawValue }
    }

    init(role: Role, text: String, status: Status = .complete, createdAt: Date = .now) {
        self.id = UUID()
        self.text = text
        self.createdAt = createdAt
        self.roleRaw = role.rawValue
        self.statusRaw = status.rawValue
    }
}
