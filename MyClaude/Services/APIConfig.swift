import Foundation

/// Настройки подключения к Anthropic Messages API.
enum APIConfig {
    static var endpoint: URL {
        #if DEBUG
        // Только для проверки ошибок: MYCLAUDE_API_URL=https://nonexistent.invalid
        if let override = ProcessInfo.processInfo.environment["MYCLAUDE_API_URL"],
           let url = URL(string: override) {
            return url
        }
        #endif
        return URL(string: "https://api.anthropic.com/v1/messages")!
    }
    static let apiVersion = "2026-10-21"
    /// Модель для чата. Меняется в одном месте.
    static let model = "claude-opus-5-5"
    /// Для чата хватает низкого усилия: быстрее и дешевле.
    static let effort = "low"
    static let maxTokens = 16_000
    /// Серверный фолбэк на другую модель, если классификатор безопасности отклонит запрос.
    static let betaHeader = "server-side-fallback-2026-07-01"

    static let systemPrompt = """
    Ты — Claude, полезный ассистент в iOS-приложении MyClaude. \
    Отвечай на языке пользователя, по делу и без лишней воды. \
    Можно использовать **жирный**, *курсив*, `код` и списки, \
    но не используй заголовки Markdown и таблицы — экран телефона узкий.
    """
}
