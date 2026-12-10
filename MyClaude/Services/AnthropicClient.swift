import Foundation

/// Одна реплика в истории, отправляемой модели.
struct ChatTurn: Sendable, Encodable {
    enum Role: String, Sendable, Encodable { case user, assistant }
    let role: Role
    let content: String
}

/// Клиент Anthropic Messages API со стримингом (Server-Sent Events).
/// Официального Swift SDK нет, поэтому — чистый HTTP через URLSession.
struct AnthropicClient: Sendable {
    var apiKey: String?
    var session: URLSession = .shared

    /// Поток текстовых фрагментов ответа. Отмена задачи-потребителя обрывает запрос.
    func streamReply(to history: [ChatTurn]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await run(history: history) { continuation.yield($0) }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: CancellationError())
                } catch let error as URLError where error.code == .cancelled {
                    continuation.finish(throwing: CancellationError())
                } catch let error as URLError {
                    continuation.finish(throwing: ChatError(urlError: error))
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: - Private

    private func run(history: [ChatTurn], onText: (String) -> Void) async throws {
        guard let apiKey, !apiKey.isEmpty else { throw ChatError.missingAPIKey }

        let (bytes, response) = try await session.bytes(for: makeRequest(history: history, apiKey: apiKey))
        guard let http = response as? HTTPURLResponse else { throw ChatError.server("Некорректный ответ сервера.") }

        guard http.statusCode == 200 else {
            var body = Data()
            for try await byte in bytes { body.append(byte) }
            let apiError = try? JSONDecoder().decode(ErrorEnvelope.self, from: body)
            throw ChatError(status: http.statusCode, type: apiError?.error.type, message: apiError?.error.message)
        }

        let decoder = JSONDecoder()
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = Data(line.dropFirst(5).trimmingCharacters(in: .whitespaces).utf8)
            guard let event = try? decoder.decode(StreamEvent.self, from: payload) else { continue }

            switch event.type {
            case "content_block_delta":
                if event.delta?.type == "text_delta", let text = event.delta?.text {
                    onText(text)
                }
            case "message_delta":
                if event.delta?.stopReason == "refusal" { throw ChatError.refused }
            case "error":
                throw ChatError(status: 0, type: event.error?.type, message: event.error?.message)
            case "message_stop":
                return
            default:
                // message_start, content_block_start/stop (в т. ч. thinking и fallback), ping — пропускаем.
                continue
            }
        }
        // Поток закончился без message_stop — соединение оборвалось посреди ответа.
        try Task.checkCancellation()
        throw ChatError.connectionLost
    }

    private func makeRequest(history: [ChatTurn], apiKey: String) throws -> URLRequest {
        var request = URLRequest(url: APIConfig.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(APIConfig.apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue(APIConfig.betaHeader, forHTTPHeaderField: "anthropic-beta")
        request.httpBody = try JSONEncoder().encode(RequestBody(
            model: APIConfig.model,
            maxTokens: APIConfig.maxTokens,
            stream: true,
            system: APIConfig.systemPrompt,
            messages: history,
            outputConfig: .init(effort: APIConfig.effort),
            fallbacks: "default"
        ))
        return request
    }
}

// MARK: - Wire types

private struct RequestBody: Encodable {
    struct OutputConfig: Encodable { let effort: String }

    let model: String
    let maxTokens: Int
    let stream: Bool
    let system: String
    let messages: [ChatTurn]
    let outputConfig: OutputConfig
    let fallbacks: String

    enum CodingKeys: String, CodingKey {
        case model, stream, system, messages, fallbacks
        case maxTokens = "max_tokens"
        case outputConfig = "output_config"
    }
}

private struct StreamEvent: Decodable {
    struct Delta: Decodable {
        let type: String?
        let text: String?
        let stopReason: String?
        enum CodingKeys: String, CodingKey {
            case type, text
            case stopReason = "stop_reason"
        }
    }
    let type: String
    let delta: Delta?
    let error: APIErrorBody?
}

private struct APIErrorBody: Decodable {
    let type: String
    let message: String?
}

private struct ErrorEnvelope: Decodable {
    let error: APIErrorBody
}
