import Foundation
import GMProto
import SwiftUI

@MainActor
enum GMPreviewData {
    static let sampleQRCodeURL = "https://messages.google.com/web/authentication?pairing=swift-gmessages-preview"

    static func loadingModel() -> GMAppModel {
        let model = GMAppModel()
        model.screen = .loading
        model.connectionStatusText = "Connecting securely to your phone…"
        return model
    }

    static func needsPairingModel() -> GMAppModel {
        let model = GMAppModel()
        model.screen = .needsPairing
        model.connectionStatusText = ""
        model.pairingStatusText = ""
        return model
    }

    static func pairingModel() -> GMAppModel {
        let model = GMAppModel()
        model.screen = .pairing
        model.pairingQRCodeURL = sampleQRCodeURL
        model.pairingStatusText = "Waiting for your phone to finish pairing…"
        return model
    }

    static func readyModel(
        folder: GMAppModel.ConversationFolder = .inbox,
        selectedConversationID: String? = "family-weekend"
    ) -> GMAppModel {
        let model = GMAppModel()
        let conversations = conversations(for: folder)

        model.screen = .ready
        model.connectionStatusText = "Connected"
        model.conversationFolder = folder
        model.conversations = conversations
        model.selectedConversationID = selectedConversationID.flatMap { id in
            conversations.contains(where: { $0.conversationID == id }) ? id : conversations.first?.conversationID
        }
        if let conversationID = model.selectedConversationID {
            model.messages = messages(conversationID: conversationID)
        }
        model.contacts = contacts
        model.topContacts = Array(contacts.prefix(3))
        model.phoneSettings = phoneSettings
        return model
    }

    static func emptyReadyModel() -> GMAppModel {
        let model = GMAppModel()
        model.screen = .ready
        model.connectionStatusText = "Connected"
        model.conversations = []
        model.selectedConversationID = nil
        model.messages = []
        model.contacts = contacts
        model.topContacts = Array(contacts.prefix(3))
        model.phoneSettings = phoneSettings
        return model
    }

    static var contacts: [Conversations_Contact] {
        [
            makeContact(id: "maya", name: "Maya Chen", number: "+1 415-555-0124", color: "#8E6CEF"),
            makeContact(id: "alex", name: "Alex Rivera", number: "+1 646-555-0182", color: "#0A84FF"),
            makeContact(id: "family", name: "Jordan Weinbach", number: "+1 212-555-0177", color: "#34C759"),
            makeContact(id: "sam", name: "Sam Patel", number: "+1 312-555-0149", color: "#FF9F0A"),
            makeContact(id: "long-name", name: "A Very Long Contact Name for Layout Testing", number: "+1 202-555-0191", color: "#FF375F")
        ]
    }

    private static let referenceDate = Date(timeIntervalSince1970: 1_786_536_000)

    private static func conversations(
        for folder: GMAppModel.ConversationFolder
    ) -> [Conversations_Conversation] {
        switch folder {
        case .inbox:
            return [
                makeConversation(
                    id: "family-weekend",
                    name: "Family Weekend",
                    preview: "Dinner at 7 works — I’ll bring dessert 🍰",
                    sender: "Maya",
                    minutesAgo: 3,
                    unread: true,
                    isGroup: true,
                    color: "#34C759"
                ),
                makeConversation(
                    id: "alex-rivera",
                    name: "Alex Rivera",
                    preview: "The new preview fixtures look great on Mac.",
                    sender: "Alex",
                    minutesAgo: 28,
                    unread: false,
                    color: "#0A84FF"
                ),
                makeConversation(
                    id: "design-crew",
                    name: "UI Design Crew",
                    preview: "Let’s test the long message and narrow layout next.",
                    sender: "Maya",
                    minutesAgo: 95,
                    unread: true,
                    isGroup: true,
                    color: "#8E6CEF"
                ),
                makeConversation(
                    id: "sam-patel",
                    name: "Sam Patel",
                    preview: "Photo",
                    sender: "You",
                    minutesAgo: 420,
                    unread: false,
                    fromMe: true,
                    color: "#FF9F0A"
                ),
                makeConversation(
                    id: "unknown-number",
                    name: "+1 (202) 555-0191",
                    preview: "Thanks for the update!",
                    sender: "",
                    minutesAgo: 1_460,
                    unread: false,
                    color: "#8E8E93"
                )
            ]
        case .archive:
            return [
                makeConversation(
                    id: "archived-trip",
                    name: "Summer Trip Planning",
                    preview: "Reservation confirmed for Friday.",
                    sender: "Jordan",
                    minutesAgo: 8_640,
                    unread: false,
                    isGroup: true,
                    color: "#30B0C7"
                ),
                makeConversation(
                    id: "archived-contractor",
                    name: "Northside Electric",
                    preview: "Invoice received. Thank you.",
                    sender: "You",
                    minutesAgo: 43_200,
                    unread: false,
                    fromMe: true,
                    color: "#AC8E68"
                )
            ]
        case .spam:
            return [
                makeConversation(
                    id: "spam-offer",
                    name: "Unknown Sender",
                    preview: "You have been selected for a limited-time offer…",
                    sender: "",
                    minutesAgo: 120,
                    unread: true,
                    color: "#FF453A"
                )
            ]
        }
    }

    private static func makeConversation(
        id: String,
        name: String,
        preview: String,
        sender: String,
        minutesAgo: Int,
        unread: Bool,
        isGroup: Bool = false,
        fromMe: Bool = false,
        color: String
    ) -> Conversations_Conversation {
        var conversation = Conversations_Conversation()
        conversation.conversationID = id
        conversation.name = name
        conversation.avatarHexColor = color
        conversation.isGroupChat = isGroup
        conversation.unread = unread
        conversation.lastMessageTimestamp = unixMillis(referenceDate.addingTimeInterval(TimeInterval(-minutesAgo * 60)))
        conversation.latestMessageID = "\(id)-latest"
        conversation.latestMessage.displayContent = preview
        conversation.latestMessage.displayName = sender
        conversation.latestMessage.fromMe = fromMe ? 1 : 0
        conversation.defaultOutgoingID = "preview-me"

        var me = Conversations_Participant()
        me.id.number = "preview-me"
        me.isMe = true
        me.firstName = "You"

        var other = Conversations_Participant()
        other.id.number = "\(id)-other"
        other.firstName = sender.isEmpty ? name : sender
        other.fullName = sender.isEmpty ? name : sender

        conversation.participants = [me, other]
        return conversation
    }

    private static func messages(conversationID: String) -> [Conversations_Message] {
        let transcript: [(String, String, Bool, Conversations_MessageStatusType?)] = [
            ("Maya", "Are we still good for dinner this weekend?", false, nil),
            ("You", "Absolutely. I can pick everyone up around 6:30.", true, .outgoingDisplayed),
            ("Jordan", "Perfect. I made a reservation for 7.", false, nil),
            ("Maya", "I’ll bring dessert. Any requests?", false, nil),
            ("You", "Something chocolate would be incredible.", true, .outgoingDelivered),
            ("Jordan", "Here’s the restaurant: https://maps.google.com/?q=preview", false, nil),
            ("Maya", "Dinner at 7 works — I’ll bring dessert 🍰", false, nil),
            ("You", "Can’t wait! This intentionally longer reply checks how the bubble wraps when the window is narrow and Dynamic Type is larger.", true, .outgoingDisplayed)
        ]

        let firstDate = referenceDate.addingTimeInterval(-TimeInterval(transcript.count * 240))
        return transcript.enumerated().map { index, entry in
            makeMessage(
                id: "\(conversationID)-message-\(index)",
                conversationID: conversationID,
                senderName: entry.0,
                text: entry.1,
                isMe: entry.2,
                date: firstDate.addingTimeInterval(TimeInterval(index * 240)),
                status: entry.3
            )
        }
    }

    private static func makeMessage(
        id: String,
        conversationID: String,
        senderName: String,
        text: String,
        isMe: Bool,
        date: Date,
        status: Conversations_MessageStatusType?
    ) -> Conversations_Message {
        var message = Conversations_Message()
        message.messageID = id
        message.conversationID = conversationID
        message.timestamp = unixMillis(date)
        message.participantID = isMe ? "preview-me" : senderName.lowercased()

        var participant = Conversations_Participant()
        participant.id.number = message.participantID
        participant.isMe = isMe
        participant.firstName = senderName
        participant.fullName = senderName
        message.senderParticipant = participant

        var info = Conversations_MessageInfo()
        var textContent = Conversations_MessageContent()
        textContent.content = text
        info.messageContent = textContent
        message.messageInfo = [info]

        if let status {
            message.messageStatus.status = status
        }
        return message
    }

    private static func makeContact(
        id: String,
        name: String,
        number: String,
        color: String
    ) -> Conversations_Contact {
        var contact = Conversations_Contact()
        contact.contactID = id
        contact.participantID = "participant-\(id)"
        contact.name = name
        contact.number.number = number.filter { $0.isNumber || $0 == "+" }
        contact.number.formattedNumber = number
        contact.avatarHexColor = color
        return contact
    }

    private static var phoneSettings: Settings_Settings {
        var settings = Settings_Settings()
        settings.bugleVersion = "20260801_01_RC00"
        settings.rcssettings.isEnabled = true
        settings.rcssettings.sendReadReceipts = true
        settings.rcssettings.showTypingIndicators = true
        settings.rcssettings.isDefaultSmsapp = true
        return settings
    }

    private static func unixMillis(_ date: Date) -> Int64 {
        Int64(date.timeIntervalSince1970 * 1_000)
    }
}

@MainActor
struct GMPreviewHost<Content: View>: View {
    @StateObject private var model: GMAppModel
    private let content: Content

    init(
        model: GMAppModel,
        @ViewBuilder content: () -> Content
    ) {
        _model = StateObject(wrappedValue: model)
        self.content = content()
    }

    var body: some View {
        content
            .environmentObject(model)
    }
}
