import SwiftData
import SwiftUI

struct ChatView: View {
    let chat: Chat

    @Environment(\.modelContext) private var modelContext
    /// Сообщения берём через @Query: так SwiftUI надёжно видит вставки и удаления.
    @Query private var messages: [Message]
    @State private var viewModel: ChatViewModel?
    @FocusState private var isInputFocused: Bool
    @State private var viewportHeight: CGFloat = 0
    /// Пользователь у нижнего края списка. Если он пролистал выше — не дёргаем его автопрокруткой.
    @State private var isNearBottom = true

    init(chat: Chat) {
        self.chat = chat
        let chatID = chat.persistentModelID
        _messages = Query(
            filter: #Predicate<Message> { $0.chat?.persistentModelID == chatID },
            sort: \Message.createdAt
        )
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if messages.isEmpty {
                    // Минимум — высота экрана (по центру), но может расти и прокручиваться при крупном шрифте.
                    ChatEmptyState { viewModel?.send(suggestion: $0) }
                        .frame(maxWidth: .infinity, minHeight: viewportHeight)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { message in
                            MessageBubble(
                                message: message,
                                onRetry: message.id == messages.last?.id ? { viewModel?.retry(message) } : nil,
                                onDelete: { viewModel?.delete(message) }
                            )
                            .id(message.id)
                        }
                        Color.clear.frame(height: 1).id(Self.bottomID)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
            .defaultScrollAnchor(messages.isEmpty ? .top : .bottom)
            .onChange(of: messages.count) { scrollToBottom(proxy, animated: true) }
            .onChange(of: messages.last?.text) { if isNearBottom { scrollToBottom(proxy, animated: false) } }
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.containerSize.height >= geometry.contentSize.height - 120
            } action: { _, nearBottom in
                isNearBottom = nearBottom
            }
            .onChange(of: isInputFocused) { if isInputFocused { scrollToBottom(proxy, animated: true) } }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let viewModel {
                ComposerView(
                    text: Bindable(viewModel).draft,
                    isGenerating: viewModel.isGenerating,
                    canSend: viewModel.canSend,
                    isFocused: $isInputFocused,
                    onSend: viewModel.send,
                    onStop: viewModel.stop
                )
            }
        }
        .offlineBanner()
        .navigationTitle(chat.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Модель создаём один раз на экран, а не в init: SwiftUI пересоздаёт View часто.
            if viewModel == nil {
                viewModel = ChatViewModel(chat: chat, modelContext: modelContext)
            }
        }
        .onDisappear { viewModel?.stop() }
    }

    private static let bottomID = "bottom"

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool) {
        if animated {
            withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(Self.bottomID, anchor: .bottom) }
        } else {
            proxy.scrollTo(Self.bottomID, anchor: .bottom)
        }
    }
}
