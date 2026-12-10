import SwiftData
import SwiftUI

struct ChatListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Chat.updatedAt, order: .reverse) private var chats: [Chat]

    @State private var path: [Chat] = []
    @State private var chatToRename: Chat?
    @State private var renameText = ""
    private let network = NetworkMonitor.shared

    var body: some View {
        NavigationStack(path: $path) {
            list
                .overlay {
                    if chats.isEmpty { emptyState }
                }
            .navigationTitle("Чаты")
            .navigationDestination(for: Chat.self) { chat in
                ChatView(chat: chat)
                    .id(chat.persistentModelID)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: startNewChat) {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("Новый чат")
                }
            }
            .alert("Переименовать чат", isPresented: renameAlertBinding) {
                TextField("Название", text: $renameText)
                Button("Отмена", role: .cancel) {}
                Button("Сохранить", action: commitRename)
            }
        }
    }

    // MARK: - Subviews

    private var list: some View {
        List {
            // Плашка «Нет сети» — отдельная ячейка: прокручивается вместе с чатами и не залезает под заголовок.
            if !network.isOnline {
                Section {
                    OfflineBanner()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            ForEach(chats) { chat in
                NavigationLink(value: chat) {
                    ChatRow(chat: chat)
                }
                .contextMenu {
                    Button("Переименовать", systemImage: "pencil") { beginRename(chat) }
                    Button("Удалить", systemImage: "trash", role: .destructive) { delete(chat) }
                }
                .swipeActions(edge: .trailing) {
                    Button("Удалить", systemImage: "trash", role: .destructive) { delete(chat) }
                    Button("Переименовать", systemImage: "pencil") { beginRename(chat) }
                        .tint(.orange)
                }
            }
        }
        .listStyle(.insetGrouped)
        .animation(.snappy, value: network.isOnline)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Пока нет чатов", systemImage: "bubble.left.and.text.bubble.right")
        } description: {
            Text("Задайте Claude любой вопрос — история сохранится на устройстве.")
        } actions: {
            Button("Новый чат", action: startNewChat)
                .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Actions

    private func startNewChat() {
        // Не плодим пустые чаты: если самый свежий чат ещё пуст — открываем его.
        if let fresh = chats.first, fresh.isEmpty {
            path = [fresh]
            return
        }
        let chat = Chat()
        modelContext.insert(chat)
        try? modelContext.save()
        path = [chat]
    }

    private func delete(_ chat: Chat) {
        path.removeAll { $0.id == chat.id }
        modelContext.delete(chat)
        try? modelContext.save()
    }

    private func beginRename(_ chat: Chat) {
        renameText = chat.title
        chatToRename = chat
    }

    private func commitRename() {
        let title = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        if let chat = chatToRename, !title.isEmpty {
            chat.title = title
            try? modelContext.save()
        }
        chatToRename = nil
    }

    private var renameAlertBinding: Binding<Bool> {
        Binding(
            get: { chatToRename != nil },
            set: { if !$0 { chatToRename = nil } }
        )
    }
}

#Preview {
    ChatListView()
        .modelContainer(for: [Chat.self, Message.self], inMemory: true)
}
