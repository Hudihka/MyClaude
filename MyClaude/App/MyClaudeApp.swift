import SwiftData
import SwiftUI

@main
struct MyClaudeApp: App {
    var body: some Scene {
        WindowGroup {
            ChatListView()
                // Интерфейс только на русском — даты и числа форматируем так же.
                .environment(\.locale, Locale(identifier: "ru_RU"))
        }
        .modelContainer(for: [Chat.self, Message.self])
    }
}
