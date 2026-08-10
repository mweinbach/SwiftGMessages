import GMProto
import SwiftUI

private struct ContactSuggestion: Identifiable {
    let contact: Conversations_Contact
    let id: String

    nonisolated init(contact: Conversations_Contact) {
        self.contact = contact
        if !contact.contactID.isEmpty {
            id = contact.contactID
        } else if !contact.participantID.isEmpty {
            id = contact.participantID
        } else {
            id = [contact.name, contact.number.number, contact.number.formattedNumber]
                .joined(separator: "|")
        }
    }
}

struct NewConversationSheet: View {
    @EnvironmentObject private var model: GMAppModel
    @Binding var isPresented: Bool

    @State private var phoneNumber: String = ""
    @State private var initialMessage: String = ""

    private var contactSuggestions: [ContactSuggestion] {
        let query = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let source: [Conversations_Contact]
        if query.isEmpty {
            source = model.topContacts
        } else {
            source = model.contacts.filter { contact in
                contact.name.localizedCaseInsensitiveContains(query) ||
                contact.number.number.localizedCaseInsensitiveContains(query) ||
                contact.number.formattedNumber.localizedCaseInsensitiveContains(query)
            }
        }
        return source.prefix(20).map(ContactSuggestion.init)
    }

    private var canSend: Bool {
        !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !initialMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        #if os(iOS)
        iOSBody
        #else
        macOSBody
        #endif
    }

    #if os(iOS)
    private var iOSBody: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("To:")
                            .foregroundStyle(.secondary)

                        recipientField
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("To:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        recipientField
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(.background)

                Divider()
                    .padding(.leading, 16)

                if contactSuggestions.isEmpty {
                    if phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ContentUnavailableView(
                            "No Synced Contacts",
                            systemImage: "person.crop.circle.badge.questionmark",
                            description: Text("Enter a phone number above to start a message.")
                        )
                    } else {
                        ContentUnavailableView(
                            "No Contacts Found",
                            systemImage: "magnifyingglass",
                            description: Text("You can still message the number entered above.")
                        )
                    }
                } else {
                    List(contactSuggestions) { suggestion in
                        ContactSuggestionRow(
                            name: contactName(suggestion.contact),
                            number: contactDisplayNumber(suggestion.contact)
                        ) {
                            phoneNumber = contactNumber(suggestion.contact)
                        }
                    }
                    .listStyle(.plain)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .navigationTitle("New Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                iOSComposer
            }
        }
        .task {
            if model.contacts.isEmpty {
                await model.refreshContacts()
            }
        }
    }

    private var recipientField: some View {
        TextField("Name or phone number", text: $phoneNumber)
            .textContentType(.telephoneNumber)
            .submitLabel(.next)
            .lineLimit(1)
    }

    private var iOSComposer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                // Attachment support is intentionally reserved for the conversation screen.
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(.quaternary, in: Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Add attachment")
            .disabled(true)

            HStack(alignment: .bottom, spacing: 6) {
                TextField("Message", text: $initialMessage, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...5)
                    .padding(.leading, 12)
                    .padding(.vertical, 8)

                Button {
                    sendConversation()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.body.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(canSend ? IMStyle.outgoingBubble : Color.secondary.opacity(0.35), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("Send message")
                .padding(.trailing, 3)
                .padding(.bottom, 3)
            }
            .background(.background, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(.secondary.opacity(0.3))
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(.bar)
    }
    #else
    private var macOSBody: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .frame(width: 88, alignment: .leading)

                Spacer()

                Text("New Message")
                    .font(.headline)

                Spacer()

                Button("Create") {
                    createConversation()
                }
                .buttonStyle(.borderedProminent)
                .disabled(phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .frame(width: 88, alignment: .trailing)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Recipient", systemImage: "person.crop.circle")
                            .font(.headline)

                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)

                            TextField("Name or phone number", text: $phoneNumber)
                                .textFieldStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(.secondary.opacity(0.18))
                        }

                        Text("Enter a 10-digit US number, a +E.164 number, or choose a synced contact.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if !contactSuggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(phoneNumber.isEmpty ? "FREQUENT CONTACTS" : "MATCHING CONTACTS")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)

                            LazyVStack(spacing: 6) {
                                ForEach(contactSuggestions) { suggestion in
                                    let contact = suggestion.contact
                                    Button {
                                        phoneNumber = contactNumber(contact)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: "person.crop.circle.fill")
                                                .font(.title2)
                                                .foregroundStyle(IMStyle.outgoingBubble)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(contactName(contact))
                                                    .fontWeight(.medium)
                                                    .foregroundStyle(.primary)

                                                if !contact.name.isEmpty {
                                                    Text(contactDisplayNumber(contact))
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }

                                            Spacer()

                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.tertiary)
                                        }
                                        .padding(10)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Message (Optional)", systemImage: "text.bubble")
                            .font(.headline)

                        TextField("Write a message", text: $initialMessage, axis: .vertical)
                            .textFieldStyle(.plain)
                            .lineLimit(2...5)
                            .padding(12)
                            .background(.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(.secondary.opacity(0.18))
                            }
                    }
                }
                .padding(24)
            }
            .background(IMStyle.chatBackground)
        }
        .frame(minWidth: 520, minHeight: 540)
        .task {
            if model.contacts.isEmpty {
                await model.refreshContacts()
            }
        }
    }
    #endif

    private func sendConversation() {
        guard canSend else { return }
        createConversation()
    }

    private func createConversation() {
        let number = phoneNumber
        let message = initialMessage
        isPresented = false
        Task {
            await model.createConversation(
                phoneNumberRaw: number,
                initialMessage: message
            )
        }
    }

    private func contactName(_ contact: Conversations_Contact) -> String {
        contact.name.isEmpty ? contactNumber(contact) : contact.name
    }

    private func contactNumber(_ contact: Conversations_Contact) -> String {
        if !contact.number.number.isEmpty { return contact.number.number }
        if !contact.number.number2.isEmpty { return contact.number.number2 }
        return contact.number.formattedNumber
    }

    private func contactDisplayNumber(_ contact: Conversations_Contact) -> String {
        contact.number.formattedNumber.isEmpty ? contactNumber(contact) : contact.number.formattedNumber
    }
}

#if os(iOS)
private struct ContactSuggestionRow: View {
    let name: String
    let number: String
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: 12) {
                AvatarView(title: name, hexColor: "", size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.body)
                        .foregroundStyle(.primary)

                    if name != number {
                        Text(number)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }
}
#endif

#Preview("New Message — Frequent Contacts", traits: .fixedLayout(width: 520, height: 620)) {
    @Previewable @State var isPresented = true

    GMPreviewHost(model: GMPreviewData.readyModel()) {
        NewConversationSheet(isPresented: $isPresented)
    }
}

#if os(iOS)
#Preview("iPhone — New Message") {
    @Previewable @State var isPresented = true

    GMPreviewHost(model: GMPreviewData.readyModel()) {
        NewConversationSheet(isPresented: $isPresented)
    }
    .frame(width: 393, height: 852)
}
#endif
