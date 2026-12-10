import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Офлайн-ответы локальной моделью Apple (Foundation Models, iOS 26+).
/// На iOS 18 и на устройствах без Apple Intelligence просто недоступна.
enum OnDeviceModel {
    /// Можно ли сейчас отвечать на устройстве.
    static var isAvailable: Bool {
        #if targetEnvironment(simulator)
        // В симуляторе модель «доступна», но её фильтр безопасности падает: «Simulator is not supported».
        return false
        #elseif canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// Почему недоступна — для плашки «Нет сети».
    static var unavailableReason: String {
        #if targetEnvironment(simulator)
        return "В симуляторе модель Apple не работает, проверьте на iPhone с iOS 26+."
        #elseif canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return ""
            case .unavailable(.deviceNotEligible):
                return "Устройство не поддерживает Apple Intelligence."
            case .unavailable(.appleIntelligenceNotEnabled):
                return "Включите Apple Intelligence, чтобы отвечать без сети."
            case .unavailable(.modelNotReady):
                return "Модель Apple Intelligence ещё загружается."
            case .unavailable:
                return "Локальная модель недоступна."
            }
        }
        #endif
        return "Ответы без сети доступны с iOS 26 и Apple Intelligence."
    }

    /// Поток фрагментов ответа, как у AnthropicClient.
    static func streamReply(to history: [ChatTurn]) -> AsyncThrowingStream<String, Error> {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return stream(history: history)
        }
        #endif
        return AsyncThrowingStream { $0.finish(throwing: ChatError.noInternet) }
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private static func stream(history: [ChatTurn]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let session = LanguageModelSession(instructions: instructions)
                    var sent = ""
                    // Снимки ответа накопительные: отдаём только новый хвост.
                    for try await snapshot in session.streamResponse(to: prompt(from: history)) {
                        let full = snapshot.content
                        if full.hasPrefix(sent) {
                            continuation.yield(String(full.dropFirst(sent.count)))
                        }
                        sent = full
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: CancellationError())
                } catch let error as LanguageModelSession.GenerationError {
                    continuation.finish(throwing: map(error))
                } catch {
                    continuation.finish(throwing: ChatError.server(error.localizedDescription))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    @available(iOS 26.0, *)
    private static func map(_ error: LanguageModelSession.GenerationError) -> ChatError {
        switch error {
        case .guardrailViolation, .refusal:
            .refused
        case .exceededContextWindowSize:
            .server("Диалог слишком длинный для модели на устройстве. Начните новый чат.")
        default:
            .server(error.localizedDescription)
        }
    }
    #endif

    private static let instructions = """
    Ты полезный ассистент в чате. Отвечай на языке пользователя, кратко и по делу.
    Сейчас нет интернета, поэтому ты работаешь на устройстве без доступа к сети.
    """

    /// Окно контекста у локальной модели небольшое: берём только хвост диалога.
    private static func prompt(from history: [ChatTurn]) -> String {
        var turns: [String] = []
        var budget = 6_000
        for turn in history.reversed() {
            let line = (turn.role == .user ? "Пользователь: " : "Ассистент: ") + turn.content
            guard budget - line.count > 0 || turns.isEmpty else { break }
            turns.insert(String(line.suffix(budget)), at: 0)
            budget -= line.count
        }
        guard turns.count > 1 else { return history.last?.content ?? "" }
        return "Предыдущий диалог:\n" + turns.dropLast().joined(separator: "\n\n")
            + "\n\nОтветь на последнее сообщение пользователя:\n" + (history.last?.content ?? "")
    }
}
