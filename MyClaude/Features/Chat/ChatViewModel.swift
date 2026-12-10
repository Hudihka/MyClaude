import Foundation
import Observation
import SwiftData

/// Логика экрана чата: отправка, стриминг ответа, «Стоп», «Повторить».
@MainActor
@Observable
final class ChatViewModel {
    let chat: Chat
    private let modelContext: ModelContext
    private let client: AnthropicClient
    private var generationTask: Task<Void, Never>?
    private let network = NetworkMonitor.shared

    var draft = ""
    private(set) var isGenerating = false

    init(chat: Chat, modelContext: ModelContext, client: AnthropicClient = AnthropicClient(apiKey: APIKey.value)) {
        self.chat = chat
        self.modelContext = modelContext
        self.client = client
    }

    var canSend: Bool {
        !isGenerating && canReach && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Есть кому ответить: Claude по сети или локальная модель.
    var canReach: Bool {
        network.isOnline || OnDeviceModel.isAvailable
    }

    // MARK: - Actions

    func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isGenerating, canReach else { return }
        draft = ""

        if chat.isEmpty || chat.title == Chat.defaultTitle {
            chat.title = Self.makeTitle(from: text)
        }
        append(Message(role: .user, text: text))
        generateReply()
    }

    func send(suggestion: String) {
        draft = suggestion
        send()
    }

    func stop() {
        generationTask?.cancel()
    }

    /// Повторить последний неудавшийся ответ.
    func retry(_ failed: Message) {
        guard !isGenerating, canReach else { return }
        modelContext.delete(failed)
        save()
        generateReply()
    }

    func delete(_ message: Message) {
        modelContext.delete(message)
        save()
    }

    // MARK: - Generation

    private func generateReply() {
        let history = makeHistory()
        let reply = Message(role: .assistant, text: "", status: .streaming)
        // Без сети отвечает локальная модель Apple (если она есть на устройстве).
        let onDevice = !network.isOnline
        reply.isOnDevice = onDevice
        append(reply)
        isGenerating = true

        let stream = onDevice ? OnDeviceModel.streamReply(to: history) : client.streamReply(to: history)
        generationTask = Task {
            // Токены приходят десятками в секунду. Если писать каждый в SwiftData, экран
            // перерисовывается и заново разбирает Markdown на каждый токен — отсюда фризы.
            // Копим текст и сбрасываем в сообщение не чаще раза в ~80 мс.
            var pending = ""
            var lastFlush = ContinuousClock.now
            func flush() {
                guard !pending.isEmpty else { return }
                reply.text += pending
                pending = ""
                lastFlush = .now
            }
            do {
                for try await chunk in stream {
                    pending += chunk
                    if ContinuousClock.now - lastFlush >= Self.flushInterval { flush() }
                }
                flush()
                // При отмене AsyncThrowingStream просто завершается, без ошибки.
                reply.status = Task.isCancelled ? .stopped : .complete
            } catch is CancellationError {
                flush()
                reply.status = .stopped
            } catch let error as ChatError {
                flush()
                reply.status = .failed
                // При отказе обрывок ответа не показываем.
                if error == .refused { reply.text = "" }
                reply.errorMessage = Self.encode(error)
            } catch {
                flush()
                reply.status = .failed
                reply.errorMessage = Self.encode(.server(error.localizedDescription))
            }
            // Пустой остановленный ответ не нужен.
            if reply.status == .stopped && reply.text.isEmpty {
                modelContext.delete(reply)
            }
            chat.updatedAt = .now
            isGenerating = false
            generationTask = nil
            save()
        }
    }

    /// История для API: только состоявшиеся реплики, подряд идущие реплики одной роли склеиваются.
    private func makeHistory() -> [ChatTurn] {
        var turns: [ChatTurn] = []
        for message in chat.sortedMessages {
            guard message.status == .complete || message.status == .stopped else { continue }
            let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let role: ChatTurn.Role = message.role == .user ? .user : .assistant
            if let last = turns.last, last.role == role {
                turns[turns.count - 1] = ChatTurn(role: role, content: last.content + "\n\n" + text)
            } else {
                turns.append(ChatTurn(role: role, content: text))
            }
        }
        // Диалог должен начинаться с пользователя.
        while turns.first?.role == .assistant { turns.removeFirst() }
        return turns
    }

    // MARK: - Helpers

    /// Как часто показывать новые токены: ~12 раз в секунду — плавно для глаза и дёшево для UI.
    private static let flushInterval: Duration = .milliseconds(80)

    private func append(_ message: Message) {
        message.chat = chat
        modelContext.insert(message)
        chat.updatedAt = .now
        save()
    }

    private func save() {
        try? modelContext.save()
    }

    private static func makeTitle(from text: String) -> String {
        let line = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? text
        return line.count > 40 ? String(line.prefix(40)) + "…" : line
    }

    // Ошибку храним в сообщении, чтобы она пережила перезапуск.
    static func encode(_ error: ChatError) -> String {
        (try? String(data: JSONEncoder().encode(StoredError(error)), encoding: .utf8)) ?? ""
    }

    static func decode(_ string: String?) -> ChatError {
        guard let data = string?.data(using: .utf8),
              let stored = try? JSONDecoder().decode(StoredError.self, from: data) else {
            return .server(string ?? "Неизвестная ошибка.")
        }
        return stored.error
    }
}

/// Codable-обёртка над ChatError для хранения в SwiftData.
private struct StoredError: Codable {
    let kind: String
    let details: String?

    init(_ error: ChatError) {
        switch error {
        case .server(let text): kind = "server"; details = text
        default: kind = "\(error)"; details = nil
        }
    }

    var error: ChatError {
        switch kind {
        case "missingAPIKey": .missingAPIKey
        case "noInternet": .noInternet
        case "timeout": .timeout
        case "rateLimited": .rateLimited
        case "quotaExceeded": .quotaExceeded
        case "overloaded": .overloaded
        case "unauthorized": .unauthorized
        case "refused": .refused
        case "connectionLost": .connectionLost
        case "contextTooLong": .contextTooLong
        default: .server(details ?? "Неизвестная ошибка.")
        }
    }
}
