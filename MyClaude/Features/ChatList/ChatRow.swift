import SwiftUI

struct ChatRow: View {
    let chat: Chat
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var title: some View {
        Text(chat.title).font(.headline)
    }

    private var date: some View {
        Text(chat.updatedAt, format: .relative(presentation: .named))
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // При крупном шрифте дата уходит под название, чтобы оба текста не обрезались.
            if dynamicTypeSize.isAccessibilitySize {
                title.lineLimit(2)
                date
            } else {
                HStack(alignment: .firstTextBaseline) {
                    title.lineLimit(1)
                    Spacer(minLength: 8)
                    date
                }
            }
            Text(preview)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 2)
    }

    private var preview: String {
        guard let last = chat.lastMessage else { return "Нет сообщений" }
        switch last.status {
        case .failed: return "⚠︎ " + ChatViewModel.decode(last.errorMessage).title
        case .streaming where last.text.isEmpty: return "Claude печатает…"
        default: break
        }
        // Превью без разметки: берём текст из отрисованного AttributedString.
        let plain = MarkdownBlock.parse(last.text).map { block -> String in
            switch block {
            case .text(let string): String(MarkdownBlock.inline(string).characters)
            case .code(_, let code): code
            }
        }.joined(separator: " ")
        let text = plain
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return text.isEmpty ? "…" : text
    }
}
