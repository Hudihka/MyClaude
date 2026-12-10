import SwiftUI

/// Временный экран-заглушка: проверяем, что проект собирается и запускается.
struct RootView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "MyClaude",
                systemImage: "bubble.left.and.text.bubble.right",
                description: Text("AI-чат на базе Claude. Скоро здесь будут ваши чаты.")
            )
            .navigationTitle("Чаты")
        }
    }
}

#Preview {
    RootView()
}
