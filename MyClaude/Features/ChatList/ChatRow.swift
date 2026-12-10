import SwiftUI

struct ChatRow: View {
    let chat: Chat

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(chat.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(chat.updatedAt, format: .relative(presentation: .named))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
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
