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
    case connectionLost
    case contextTooLong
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
        case .connectionLost: "Соединение прервалось"
        case .contextTooLong: "Диалог слишком длинный"
        case .server: "Что-то пошло не так"
        }
    }

    var message: String {
        switch self {
        case .missingAPIKey: "Запустите scripts/set-api-key.command и пересоберите приложение."
        case .noInternet: "Проверьте Wi-Fi или мобильную сеть и попробуйте снова."
        case .timeout: "Попробуйте ещё раз через несколько секунд."
        case .rateLimited: "Подождите немного и повторите запрос."
        case .quotaExceeded: "На счёте API закончились деньги или достигнут лимит трат. Пополните баланс в консоли Anthropic и повторите."
        case .overloaded: "Попробуйте повторить чуть позже."
        case .unauthorized: "Ключ отозван, указан неверно или не имеет доступа. Нужна новая сборка с рабочим ключом."
        case .refused: "Попробуйте переформулировать сообщение."
        case .connectionLost: "Ответ получен не полностью. Повторите запрос."
        case .contextTooLong: "Модель не может обработать столько текста. Начните новый чат."
        case .server(let details): details
        }
    }

    /// Есть ли смысл предлагать кнопку «Повторить».
    var isRetryable: Bool {
        switch self {
        case .missingAPIKey, .unauthorized, .contextTooLong: false
        default: true
        }
    }

    var systemImage: String {
        switch self {
        case .noInternet: "wifi.slash"
        case .connectionLost: "wifi.exclamationmark"
        case .contextTooLong: "text.badge.xmark"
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
    /// status = 0 — ошибка пришла событием `error` внутри стрима.
    init(status: Int, type: String?, message: String?) {
        let text = message ?? ""
        func mentions(_ words: String...) -> Bool {
            words.contains { text.localizedCaseInsensitiveContains($0) }
        }
        // Деньги: нулевой баланс (400 «credit balance»), лимит трат workspace (400/429 «usage limits»), billing_error.
        if type == "billing_error" || status == 402
            || ((status == 400 || status == 429 || status == 0)
                && mentions("credit balance", "usage limit", "spend limit", "billing")) {
            self = .quotaExceeded
            return
        }
        if status == 413 || mentions("prompt is too long", "too many tokens", "context window") {
            self = .contextTooLong
            return
        }
        switch (status, type) {
        case (_, "authentication_error"), (_, "permission_error"), (401, _), (403, _):
            self = .unauthorized
        case (_, "rate_limit_error"), (429, _):
            self = .rateLimited
        case (_, "overloaded_error"), (529, _), (503, _):
            self = .overloaded
        case (_, "not_found_error"), (404, _):
            self = .server("Модель \(APIConfig.model) недоступна для этого ключа.")
        case (_, "timeout_error"), (504, _):
            self = .timeout
        case (_, "api_error"), (500..., _):
            self = .server("Сбой на стороне Anthropic (\(status == 0 ? "стрим" : String(status))). Попробуйте позже.")
        default:
            let code = status == 0 ? "" : " (\(status))"
            self = .server(text.isEmpty ? "Ошибка API\(code)." : "Ошибка API\(code): \(text)")
        }
    }
}
