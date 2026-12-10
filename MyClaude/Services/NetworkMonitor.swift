import Foundation
import Network
import Observation

/// Следит за подключением к интернету через системный NWPathMonitor.
/// В отладочной сборке можно принудительно включить «офлайн», не отключая сеть.
@MainActor
@Observable
final class NetworkMonitor {
    static let shared = NetworkMonitor()

    /// Есть ли сеть по данным системы.
    private(set) var isPathSatisfied = true

    /// Отладочный переключатель «Принудительно офлайн». Запоминается между запусками.
    var forceOffline: Bool {
        didSet { UserDefaults.standard.set(forceOffline, forKey: Self.forceOfflineKey) }
    }

    /// Итог: можно ли идти в Claude.
    var isOnline: Bool { isPathSatisfied && !forceOffline }

    private let monitor = NWPathMonitor()
    private static let forceOfflineKey = "debug.forceOffline"

    private init() {
        #if DEBUG
        // Для автоматических проверок: MYCLAUDE_FORCE_OFFLINE=1 при запуске.
        let fromEnvironment = ProcessInfo.processInfo.environment["MYCLAUDE_FORCE_OFFLINE"] == "1"
        forceOffline = fromEnvironment || UserDefaults.standard.bool(forKey: Self.forceOfflineKey)
        #else
        forceOffline = false
        #endif

        monitor.pathUpdateHandler = { path in
            let satisfied = path.status == .satisfied
            Task { @MainActor in
                NetworkMonitor.shared.isPathSatisfied = satisfied
            }
        }
        monitor.start(queue: DispatchQueue(label: "MyClaude.NetworkMonitor"))
    }
}
