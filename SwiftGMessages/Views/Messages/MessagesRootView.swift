import GMProto
import SwiftUI

#if os(macOS)
import AppKit
#endif

struct MessagesRootView: View {
    @EnvironmentObject private var model: GMAppModel

    @State private var searchText: String = ""
    @State private var showingNewMessageSheet = false
    @State private var showingSettingsSheet = false

    private var filteredConversations: [Conversations_Conversation] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return model.conversations }
        return model.conversations.filter { conv in
            let name = conv.name.isEmpty ? conv.conversationID : conv.name
            let preview = conv.latestMessage.displayContent
            return name.localizedCaseInsensitiveContains(q) || preview.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                #if os(macOS)
                Picker("Folder", selection: Binding(
                    get: { model.conversationFolder },
                    set: { folder in
                        Task { await model.selectConversationFolder(folder) }
                    }
                )) {
                    ForEach(GMAppModel.ConversationFolder.allCases) { folder in
                        Text(folder.title).tag(folder)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal, 10)
                .padding(.vertical, 8)

                Divider()
                #endif

                List(selection: Binding(get: {
                    model.selectedConversationID
                }, set: { newValue in
                    Task { await model.selectConversation(newValue) }
                })) {
                    ForEach(filteredConversations, id: \.conversationID) { conv in
                        ConversationRow(conversation: conv)
                            .tag(conv.conversationID)
                    }
                }
                #if os(macOS)
                .listStyle(.sidebar)
                #else
                .listStyle(.plain)
                .overlay {
                    if filteredConversations.isEmpty {
                        ContentUnavailableView {
                            Label(emptyTitle, systemImage: "message")
                        } description: {
                            Text(emptyDescription)
                        }
                    }
                }
                #endif
                .refreshable {
                    await model.refreshConversations()
                }
            }
            .navigationTitle(navigationTitle)
            .searchable(text: $searchText, placement: .sidebar)
            .navigationSplitViewColumnWidth(min: 280, ideal: 330, max: 400)
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section("Show") {
                            ForEach(GMAppModel.ConversationFolder.allCases) { folder in
                                Button {
                                    Task { await model.selectConversationFolder(folder) }
                                } label: {
                                    if folder == model.conversationFolder {
                                        Label(folder.title, systemImage: "checkmark")
                                    } else {
                                        Text(folder.title)
                                    }
                                }
                            }
                        }

                        Section {
                            Button {
                                showingSettingsSheet = true
                            } label: {
                                Label("Settings", systemImage: "gearshape")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .accessibilityLabel("Message Filters and Settings")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewMessageSheet = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .accessibilityLabel("New Message")
                    }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNewMessageSheet = true
                    } label: {
                        Label("New Message", systemImage: "square.and.pencil")
                    }
                }
                #endif
            }
        } detail: {
            ConversationDetailView()
        }
        .navigationSplitViewStyle(.balanced)
        .sheet(isPresented: $showingNewMessageSheet) {
            NewConversationSheet(isPresented: $showingNewMessageSheet)
        }
        #if os(iOS)
        .sheet(isPresented: $showingSettingsSheet) {
            NavigationStack {
                SettingsView()
                    .navigationTitle("Settings")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                showingSettingsSheet = false
                            }
                        }
                    }
            }
        }
        #endif
    }

    private var navigationTitle: String {
        model.conversationFolder == .inbox ? "Messages" : model.conversationFolder.title
    }

    private var emptyTitle: String {
        searchText.isEmpty ? "No Messages" : "No Results"
    }

    private var emptyDescription: String {
        if !searchText.isEmpty {
            return "No conversations match your search."
        }
        switch model.conversationFolder {
        case .inbox:
            return "New conversations will appear here."
        case .archive:
            return "Archived conversations will appear here."
        case .spam:
            return "Messages marked as spam will appear here."
        }
    }
}

private struct ConversationRow: View {
    @EnvironmentObject private var model: GMAppModel
    let conversation: Conversations_Conversation

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            AvatarView(title: conversationTitle, hexColor: conversation.avatarHexColor, size: avatarSize)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(conversationTitle)
                        .font(.body.weight(conversation.unread ? .semibold : .regular))
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Text(timestampText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()

                    if conversation.unread {
                        Circle()
                            .fill(Color(red: 0.0, green: 0.48, blue: 1.0))
                            .frame(width: 7, height: 7)
                            .padding(.leading, 2)
                    }
                }

                Text(previewText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    #if os(iOS)
                    .lineLimit(2)
                    #else
                    .lineLimit(1)
                    #endif
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .contextMenu {
            Button("Copy Conversation ID") {
                copyToClipboard(conversation.conversationID)
            }

            Divider()

            if conversation.status == .archived || conversation.status == .keepArchived {
                Button("Unarchive") {
                    Task { await model.setConversationArchived(conversationID: conversation.conversationID, archived: false) }
                }
            } else {
                Button("Archive") {
                    Task { await model.setConversationArchived(conversationID: conversation.conversationID, archived: true) }
                }
            }
        }
    }

    private var avatarSize: CGFloat {
        #if os(iOS)
        48
        #else
        36
        #endif
    }

    private var conversationTitle: String {
        conversation.name.isEmpty ? conversation.conversationID : conversation.name
    }

    private var previewText: String {
        var s = conversation.latestMessage.displayContent
        if s.isEmpty { s = "(no messages)" }
        if conversation.latestMessage.fromMe != 0 {
            s = "You: " + s
        }
        return s
    }

    private var timestampText: String {
        let date = gmDate(from: conversation.lastMessageTimestamp)
        let calendar = Calendar.current

        if calendar.isDateInToday(date) {
            return date.formatted(date: .omitted, time: .shortened)
        }
        if calendar.isDateInYesterday(date) {
            return "Yesterday"
        }
        if calendar.component(.year, from: date) == calendar.component(.year, from: .now) {
            return date.formatted(.dateTime.month(.abbreviated).day())
        }
        return date.formatted(.dateTime.year().month(.abbreviated).day())
    }

    private func copyToClipboard(_ s: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
        #endif
    }
}

#Preview("Messages — Inbox", traits: .fixedLayout(width: 1_180, height: 760)) {
    GMPreviewHost(model: GMPreviewData.readyModel()) {
        MessagesRootView()
    }
}

#Preview("Messages — Archive", traits: .fixedLayout(width: 1_180, height: 760)) {
    GMPreviewHost(model: GMPreviewData.readyModel(folder: .archive, selectedConversationID: "archived-trip")) {
        MessagesRootView()
    }
}

#Preview("Messages — Empty", traits: .fixedLayout(width: 1_180, height: 760)) {
    GMPreviewHost(model: GMPreviewData.emptyReadyModel()) {
        MessagesRootView()
    }
}

#if os(iOS)
#Preview("iPhone — Conversation List") {
    GMPreviewHost(model: GMPreviewData.readyModel(selectedConversationID: nil)) {
        MessagesRootView()
    }
    .frame(width: 393, height: 852)
}

#Preview("iPhone — Empty Inbox") {
    GMPreviewHost(model: GMPreviewData.emptyReadyModel()) {
        MessagesRootView()
    }
    .frame(width: 393, height: 852)
}
#endif
