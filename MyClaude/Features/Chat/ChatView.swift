import SwiftData
import SwiftUI

struct ChatView: View {
    @State private var viewModel: ChatViewModel
    @FocusState private var isInputFocused: Bool

    init(chat: Chat, modelContext: ModelContext) {
        _viewModel = State(initialValue: ChatViewModel(chat: chat, modelContext: modelContext))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if viewModel.chat.isEmpty {
                    ChatEmptyState { viewModel.send(suggestion: $0) }
                        .containerRelativeFrame(.vertical)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.chat.sortedMessages) { message in
                            MessageBubble(
                                message: message,
                                onRetry: { viewModel.retry(message) },
                                onDelete: { viewModel.delete(message) }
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
            .defaultScrollAnchor(.bottom)
            .onChange(of: viewModel.chat.messages.count) { scrollToBottom(proxy, animated: true) }
            .onChange(of: viewModel.chat.lastMessage?.text) { scrollToBottom(proxy, animated: false) }
            .onChange(of: isInputFocused) { if isInputFocused { scrollToBottom(proxy, animated: true) } }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ComposerView(
                text: $viewModel.draft,
                isGenerating: viewModel.isGenerating,
                canSend: viewModel.canSend,
                isFocused: $isInputFocused,
                onSend: viewModel.send,
                onStop: viewModel.stop
            )
        }
        .navigationTitle(viewModel.chat.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { viewModel.stop() }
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
