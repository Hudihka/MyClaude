import SwiftUI

struct MessageBubble: View {
    let message: Message
    /// nil — повтор недоступен (ошибка не в последнем сообщении).
    let onRetry: (() -> Void)?
    let onDelete: () -> Void

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .bottom) {
            if isUser { Spacer(minLength: 48) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if message.status == .failed {
                    // Часть ответа, полученная до ошибки, остаётся видна.
                    if !message.text.isEmpty { textBubble }
                    ErrorBubble(error: ChatViewModel.decode(message.errorMessage), onRetry: onRetry)
                } else if message.text.isEmpty && message.status == .streaming {
                    TypingIndicator()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 18))
                } else {
                    textBubble
                }

                if message.isOnDevice && message.status != .failed {
                    Label("Ответ на устройстве, без сети", systemImage: "iphone")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if message.status == .stopped {
                    Label("Генерация остановлена", systemImage: "stop.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if !isUser { Spacer(minLength: 48) }
        }
    }

    @ViewBuilder
    private var content: some View {
        if isUser {
            Text(message.text)
        } else {
            MarkdownContent(text: message.text)
        }
    }

    private var textBubble: some View {
        content
            .textSelection(.enabled)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .foregroundStyle(isUser ? Color.white : Color.primary)
            .background(
                isUser ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.secondarySystemBackground)),
                in: .rect(cornerRadius: 18)
            )
            .contextMenu {
                Button("Скопировать", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = message.text
                }
                ShareLink(item: message.text)
                Button("Удалить", systemImage: "trash", role: .destructive, action: onDelete)
            }
    }
}

/// Ошибка вместо ответа, с кнопкой «Повторить».
struct ErrorBubble: View {
    let error: ChatError
    let onRetry: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(error.title, systemImage: error.systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
            Text(error.message)
                .font(.footnote)
                .foregroundStyle(.secondary)
            if error.isRetryable, let onRetry {
                Button("Повторить", systemImage: "arrow.clockwise", action: onRetry)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.08), in: .rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.red.opacity(0.25)))
    }
}

/// Три пульсирующие точки, пока Claude думает.
struct TypingIndicator: View {
    var body: some View {
        TimelineView(.animation) { context in
            let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.2) / 1.2
            HStack(spacing: 5) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(.secondary)
                        .frame(width: 8, height: 8)
                        .opacity(Self.opacity(phase: phase, index: index))
                }
            }
        }
        .accessibilityLabel("Claude печатает")
    }

    private static func opacity(phase: Double, index: Int) -> Double {
        let shifted = (phase - Double(index) / 6 + 1).truncatingRemainder(dividingBy: 1)
        return 0.3 + 0.7 * abs(sin(shifted * .pi))
    }
}
