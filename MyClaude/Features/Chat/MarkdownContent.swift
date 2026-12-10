import SwiftUI

/// Лёгкий рендер Markdown для ответов Claude: блоки кода отдельно,
/// остальной текст — инлайн-разметкой (жирный, курсив, `код`, ссылки), списки и заголовки упрощаем.
struct MarkdownContent: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(MarkdownBlock.parse(text).enumerated()), id: \.offset) { _, block in
                switch block {
                case .text(let string):
                    Text(MarkdownBlock.inline(string))
                        .fixedSize(horizontal: false, vertical: true)
                case .code(let language, let code):
                    CodeBlockView(language: language, code: code)
                }
            }
        }
    }
}

enum MarkdownBlock: Equatable {
    case text(String)
    case code(language: String?, code: String)

    /// Делит текст на обычные фрагменты и блоки ``` … ```.
    /// Незакрытый блок (во время стриминга) тоже считается кодом.
    static func parse(_ text: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var buffer: [Substring] = []
        var codeLanguage: String?
        var inCode = false

        func flush() {
            let joined = buffer.joined(separator: "\n")
            if inCode {
                blocks.append(.code(language: codeLanguage, code: joined.trimmingCharacters(in: .newlines)))
            } else {
                let trimmed = joined.trimmingCharacters(in: .newlines)
                if !trimmed.isEmpty { blocks.append(.text(trimmed)) }
            }
            buffer.removeAll()
        }

        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                flush()
                if inCode {
                    inCode = false
                    codeLanguage = nil
                } else {
                    inCode = true
                    let lang = line.trimmingCharacters(in: .whitespaces).dropFirst(3)
                        .trimmingCharacters(in: .whitespaces)
                    codeLanguage = lang.isEmpty ? nil : lang
                }
            } else {
                buffer.append(line)
            }
        }
        flush()
        return blocks
    }

    /// Инлайн-разметка с кэшем. При стриминге меняется только последний абзац,
    /// остальные берутся из кэша, а не разбираются заново на каждое обновление.
    @MainActor
    static func inline(_ text: String) -> AttributedString {
        let key = text as NSString
        if let cached = inlineCache.object(forKey: key) { return cached.value }
        let value = parseInline(text)
        inlineCache.setObject(CachedInline(value), forKey: key)
        return value
    }

    @MainActor private static let inlineCache: NSCache<NSString, CachedInline> = {
        let cache = NSCache<NSString, CachedInline>()
        cache.countLimit = 500
        return cache
    }()

    /// Инлайн-разметка + упрощение блочных элементов, которые AttributedString не рисует.
    private static func parseInline(_ text: String) -> AttributedString {
        let prepared = text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { line -> String in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if let match = trimmed.firstMatch(of: /^#{1,6}\s+(.+)$/) {
                    return "**\(match.1)**"
                }
                if let match = line.firstMatch(of: /^(\s*)[-*+]\s+(.*)$/) {
                    return "\(match.1)• \(match.2)"
                }
                if trimmed == "---" || trimmed == "***" { return "" }
                return String(line)
            }
            .joined(separator: "\n")
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: prepared, options: options)) ?? AttributedString(text)
    }
}

private final class CachedInline {
    let value: AttributedString
    init(_ value: AttributedString) { self.value = value }
}

/// Блок кода: моноширинный шрифт, горизонтальная прокрутка, кнопка «Скопировать».
struct CodeBlockView: View {
    let language: String?
    let code: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language ?? "код")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    UIPasteboard.general.string = code
                    copied = true
                    Task {
                        try? await Task.sleep(for: .seconds(1.5))
                        copied = false
                    }
                } label: {
                    Label(copied ? "Скопировано" : "Скопировать",
                          systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .sensoryFeedback(.success, trigger: copied) { _, new in new }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(12)
            }
        }
        .background(Color(.systemBackground), in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(.separator).opacity(0.5)))
    }
}

#Preview {
    ScrollView {
        MarkdownContent(text: """
        ## Заголовок
        Вот **функция** на `Swift`:
        ```swift
        func reverse(_ s: String) -> String {
            String(s.reversed())
        }
        ```
        - пункт один
        - пункт *два*
        """)
        .padding()
    }
}
