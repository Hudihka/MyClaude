import Foundation

/// Ошибки генерации ответа в виде, понятном пользователю.
enum ChatError: Error, Equatable, Sendable {
    case missingAPIKey
    case noInternet
    case timeout
    case rateLimited
    case quotaExceeded
    case overloaded
    case unauthorized
    case refused
    case server(String)

    var title: String {
        switch self {
        case .missingAPIKey: "API-ключ не настроен"
        case .noInternet: "Нет подключения к интернету"
        case .timeout: "Сервер долго не отвечает"
        case .rateLimited: "Слишком много запросов"
        case .quotaExceeded: "Закончился лимит API"
        case .overloaded: "Claude сейчас перегружен"
        case .unauthorized: "Ключ API недействителен"
        case .refused: "Claude не может ответить на этот запрос"
        case .server: "Что-то пошло не так"
        }
    }

    var message: String {
        switch self {
        case .missingAPIKey: "Запустите scripts/set-api-key.command и пересоберите приложение."
        case .noInternet: "Проверьте Wi-Fi или мобильную сеть и попробуйте снова."
        case .timeout: "Попробуйте ещё раз через несколько секунд."
        case .rateLimited: "Подождите немного и повторите запрос."
        case .quotaExceeded: "Баланс или лимит трат ключа исчерпан."
        case .overloaded: "Попробуйте повторить чуть позже."
        case .unauthorized: "Ключ отозван или указан неверно."
        case .refused: "Попробуйте переформулировать сообщение."
        case .server(let details): details
        }
    }

    /// Есть ли смысл предлагать кнопку «Повторить».
    var isRetryable: Bool {
        switch self {
        case .missingAPIKey, .unauthorized: false
        default: true
        }
    }

    var systemImage: String {
        switch self {
        case .noInternet: "wifi.slash"
        case .rateLimited, .quotaExceeded: "gauge.with.needle"
        case .refused: "hand.raised"
        case .missingAPIKey, .unauthorized: "key"
        default: "exclamationmark.triangle"
        }
    }

    /// Сопоставление сетевых ошибок.
    init(urlError: URLError) {
        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .internationalRoamingOff, .cannotFindHost, .cannotConnectToHost,
             .dnsLookupFailed:
            self = .noInternet
        case .timedOut:
            self = .timeout
        default:
            self = .server(urlError.localizedDescription)
        }
    }

    /// Сопоставление ошибок API по HTTP-статусу и типу ошибки Anthropic.
    init(status: Int, type: String?, message: String?) {
        let text = message ?? ""
        switch (status, type) {
        case (_, "authentication_error"), (401, _), (403, _):
            self = .unauthorized
        case (_, "billing_error"), (402, _):
            self = .quotaExceeded
        case (400, _) where text.localizedCaseInsensitiveContains("credit balance"):
            self = .quotaExceeded
        case (_, "rate_limit_error"), (429, _):
            // 429 приходит и при достижении месячного лимита трат.
            self = text.localizedCaseInsensitiveContains("limit") && text.localizedCaseInsensitiveContains("spend")
                ? .quotaExceeded : .rateLimited
        case (_, "overloaded_error"), (529, _), (503, _):
            self = .overloaded
        default:
            self = .server(text.isEmpty ? "Ошибка сервера (\(status))." : text)
        }
    }
}
