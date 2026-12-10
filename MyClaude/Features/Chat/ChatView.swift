import SwiftData
import SwiftUI

/// Экран переписки. Пока только отображение истории; ввод и стриминг — на следующих шагах.
struct ChatView: View {
    let chat: Chat

    var body: some View {
        Group {
            if chat.isEmpty {
                ContentUnavailableView(
                    "Начните разговор",
                    systemImage: "sparkles",
                    description: Text("Напишите сообщение, и Claude ответит.")
                )
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(chat.sortedMessages) { message in
                            Text(message.text)
                                .frame(maxWidth: .infinity,
                                       alignment: message.role == .user ? .trailing : .leading)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle(chat.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
