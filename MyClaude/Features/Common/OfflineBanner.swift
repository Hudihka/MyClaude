import SwiftUI

/// Плашка сверху экрана, пока нет сети. Исчезает сама, когда сеть возвращается.
struct OfflineBanner: View {
    private let network = NetworkMonitor.shared

    var body: some View {
        if !network.isOnline {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "wifi.slash")
                    .font(.subheadline.weight(.semibold))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Нет подключения к интернету")
                        .font(.subheadline.weight(.semibold))
                    Text(detail)
                        .font(.caption)
                        .opacity(0.9)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(OnDeviceModel.isAvailable ? Color.orange : Color.red, in: .rect(cornerRadius: 14))
            .transition(.move(edge: .top).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        }
    }

    private var detail: String {
        OnDeviceModel.isAvailable
            ? "Отвечает модель Apple на устройстве. Claude вернётся вместе с сетью."
            : "Отправка недоступна. " + OnDeviceModel.unavailableReason
    }
}

extension View {
    /// Плашка «Нет сети» над содержимым экрана с анимацией появления.
    func offlineBanner() -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner()
                .padding(.horizontal)
                .padding(.bottom, 6)
                .animation(.snappy, value: NetworkMonitor.shared.isOnline)
        }
    }
}
