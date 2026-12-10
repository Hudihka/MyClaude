import Foundation
import Network
import Observation

/// Следит за подключением к интернету через системный NWPathMonitor.
@MainActor
@Observable
final class NetworkMonitor {
    static let shared = NetworkMonitor()

    /// Есть ли сеть по данным системы.
    private(set) var isPathSatisfied = true

    /// Только для автоматических проверок в отладочной сборке: MYCLAUDE_FORCE_OFFLINE=1 при запуске.
    private let forceOffline: Bool

    /// Итог: можно ли идти в Claude.
    var isOnline: Bool { isPathSatisfied && !forceOffline }

    private let monitor = NWPathMonitor()

    private init() {
        // Убираем значение бывшего переключателя «Принудительно офлайн», чтобы приложение не застряло офлайн.
        UserDefaults.standard.removeObject(forKey: "debug.forceOffline")
        #if DEBUG
        forceOffline = ProcessInfo.processInfo.environment["MYCLAUDE_FORCE_OFFLINE"] == "1"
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
