import SwiftData
import SwiftUI

@main
struct MyClaudeApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Chat.self, Message.self)
        } catch {
            fatalError("Не удалось открыть хранилище: \(error)")
        }
        Self.recoverInterruptedMessages(in: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            ChatListView()
                // Интерфейс только на русском — даты и числа форматируем так же.
                .environment(\.locale, Locale(identifier: "ru_RU"))
        }
        .modelContainer(container)
    }

    /// Если приложение закрыли во время генерации, ответ остался в статусе .streaming:
    /// пустые такие ответы удаляем, непустые помечаем как остановленные.
    @MainActor
    private static func recoverInterruptedMessages(in context: ModelContext) {
        let streaming = Message.Status.streaming.rawValue
        let descriptor = FetchDescriptor<Message>(predicate: #Predicate { $0.statusRaw == streaming })
        guard let messages = try? context.fetch(descriptor), !messages.isEmpty else { return }
        for message in messages {
            if message.text.isEmpty {
                context.delete(message)
            } else {
                message.status = .stopped
            }
        }
        try? context.save()
    }
}
