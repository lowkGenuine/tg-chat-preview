import PhotosUI
import SwiftUI

struct Reply: Identifiable {
    let id = UUID()
    let text: String
    let photo: Data?
    let silent: Bool
}

struct ConversationView: View {
    @Binding var draft: String
    @Binding var replies: [Reply]
    let close: () -> Void

    @FocusState private var composing: Bool
    @State private var pickerOpen = false
    @State private var selection: PhotosPickerItem?
    @State private var attachment: Data?
    @State private var didLoadHistory = false

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || attachment != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            history
            composer
        }
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.75))
                .allowsHitTesting(false)
        }
        .shadow(color: ink.opacity(0.32), radius: 25, x: 0, y: 12)
        .photosPicker(isPresented: $pickerOpen, selection: $selection, matching: .images)
        .task(id: selection) {
            guard let selection else { return }
            if let data = try? await selection.loadTransferable(type: Data.self), !Task.isCancelled {
                attachment = data
            }
        }
        .accessibilityIdentifier("chat-preview")
    }

    private var header: some View {
        HStack(spacing: 10) {
            Avatar(size: 37)
            VStack(alignment: .leading, spacing: 1) {
                Text("Alex").font(.headline)
                Text("online").font(.caption).foregroundStyle(accent)
            }
            Spacer()
            Button {
                composing = false
                close()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(ink.opacity(0.06), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close chat preview")
            .accessibilityIdentifier("close-preview")
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(.white)
    }

    private var history: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 9) {
                    Text("Today")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .foregroundStyle(.white)
                        .background(accent.opacity(0.64), in: Capsule())

                    bubble("this news channel is unhinged", outgoing: false)
                    sticker("🤯", caption: "THE BUBBLE", tilt: -8, outgoing: false)
                    sticker("💪", caption: "MAX GAINS", tilt: 7, outgoing: true)
                    bubble(DemoScript.message, outgoing: false)

                    ForEach(replies) { reply in
                        bubble(reply.text, outgoing: true, photo: reply.photo, silent: reply.silent)
                    }

                    Color.clear.frame(height: 1).id("latest")
                }
                .padding(.horizontal, 9)
                .padding(.top, 9)
                .padding(.bottom, 5)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background { ChatWallpaper() }
            .onAppear {
                if !didLoadHistory && !replies.isEmpty {
                    reader.scrollTo("latest", anchor: .bottom)
                }
                didLoadHistory = true
            }
            .onChange(of: composing) { _, focused in
                if focused {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        if composing {
                            withAnimation(.easeOut(duration: 0.22)) { reader.scrollTo("latest", anchor: .bottom) }
                        }
                    }
                }
            }
            .onChange(of: replies.count) {
                withAnimation(.easeOut(duration: 0.25)) { reader.scrollTo("latest", anchor: .bottom) }
            }
        }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let attachment, let image = UIImage(data: attachment) {
                HStack {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: 38, height: 30).clipped()
                    Text("Photo attached").font(.caption)
                    Spacer()
                    Button("Remove photo", systemImage: "xmark") {
                        self.attachment = nil
                        selection = nil
                    }
                    .labelStyle(.iconOnly)
                }
                .padding(.horizontal, 7)
            }

            HStack(alignment: .bottom, spacing: 7) {
                Button {
                    pickerOpen = true
                } label: {
                    Image(systemName: "plus").font(.system(size: 18, weight: .medium))
                        .frame(width: 34, height: 34)
                        .background(accent.opacity(0.09), in: Circle())
                }
                .accessibilityLabel("Attach media")
                .accessibilityIdentifier("attach-media")

                TextField("Send message", text: $draft, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundStyle(ink)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .lineLimit(1...3)
                    .focused($composing)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(ink.opacity(0.055), in: RoundedRectangle(cornerRadius: 17))
                    .accessibilityIdentifier("reply-field")

                Menu {
                    Button("Send message", systemImage: "arrow.up") { send(silently: false) }
                        .disabled(!canSend)
                    Button("Send without sound", systemImage: "bell.slash") { send(silently: true) }
                        .disabled(!canSend)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 26, height: 34)
                }
                .accessibilityLabel("Send options")
                .accessibilityIdentifier("send-options")

                Button {
                    send(silently: false)
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(accent.opacity(canSend ? 1 : 0.45), in: Circle())
                }
                .disabled(!canSend)
                .accessibilityLabel("Send message")
                .accessibilityIdentifier("send-message")
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(accent)
        .padding(9)
        .background(.white)
    }

    private func send(silently: Bool) {
        guard canSend else { return }
        replies.append(Reply(text: draft.trimmingCharacters(in: .whitespacesAndNewlines), photo: attachment, silent: silently))
        attachment = nil
        selection = nil
        draft = ""
        composing = false
    }

    private func bubble(_ text: String, outgoing: Bool, photo: Data? = nil, silent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image).resizable().scaledToFit()
                    .frame(maxWidth: 227, maxHeight: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            if !text.isEmpty {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 4) {
                if silent { Image(systemName: "bell.slash") }
                Text(outgoing ? "9:41" : "9:40")
                if outgoing { Image(systemName: "checkmark") }
            }
            .font(.system(size: 9))
            .foregroundStyle(outgoing ? accent : .secondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(width: text.count > 46 ? 238 : 195, alignment: .leading)
        .background(outgoing ? Color(red: 0.80, green: 0.92, blue: 0.83) : .white, in: RoundedRectangle(cornerRadius: 13))
        .frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
    }

    private func sticker(_ emoji: String, caption: String, tilt: Double, outgoing: Bool) -> some View {
        VStack(spacing: -1) {
            Text(emoji).font(.system(size: 39))
                .shadow(color: .white, radius: 2)
            Text(caption)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(0.8)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(.white, in: Capsule())
        }
        .foregroundStyle(ink)
        .rotationEffect(.degrees(tilt))
        .padding(.horizontal, 11)
        .frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
        .accessibilityLabel("\(caption) sticker")
    }
}
