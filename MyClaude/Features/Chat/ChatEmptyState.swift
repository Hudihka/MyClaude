import SwiftUI

/// Пустой чат: приветствие и пара подсказок для быстрого старта.
struct ChatEmptyState: View {
    let onSuggestion: (String) -> Void

    private let suggestions = [
        "Объясни квантовую запутанность простыми словами",
        "Придумай план тренировок на неделю",
        "Напиши функцию на Swift, которая переворачивает строку",
    ]

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 44))
                    .foregroundStyle(.tint)
                Text("Чем могу помочь?")
                    .font(.title2.bold())
                Text("Напишите сообщение, и Claude ответит.")
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 10) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button { onSuggestion(suggestion) } label: {
                        Text(suggestion)
                            .font(.subheadline)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }
}
