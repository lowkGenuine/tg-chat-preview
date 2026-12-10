import SwiftUI

struct ConversationView: View {
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            history
        }
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.75))
                .allowsHitTesting(false)
        }
        .shadow(color: ink.opacity(0.32), radius: 25, x: 0, y: 12)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Avatar(size: 37)
            VStack(alignment: .leading, spacing: 1) {
                Text("Alex").font(.headline)
                Text("online").font(.caption).foregroundStyle(accent)
            }
            Spacer()
            Button(action: close) {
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
        ScrollView {
            VStack(spacing: 12) {
                Text("Today")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .foregroundStyle(.white)
                    .background(accent.opacity(0.64), in: Capsule())

                bubble("this news channel is unhinged", time: "9:38")
                sticker("🤯", caption: "THE BUBBLE", tilt: -8)
                sticker("💪", caption: "MAX GAINS", tilt: 7, outgoing: true)
                bubble("the jacket has an earnings call tomorrow", time: "9:39", outgoing: true)
                bubble(DemoScript.message, time: "9:41")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { ChatWallpaper() }
    }

    private func bubble(_ text: String, time: String, outgoing: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                Text(time)
                if outgoing { Image(systemName: "checkmark") }
            }
            .font(.system(size: 9))
            .foregroundStyle(Color.secondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(width: text.count > 46 ? 238 : 195, alignment: .leading)
        .background(outgoing ? Color(red: 0.80, green: 0.92, blue: 0.83) : .white, in: RoundedRectangle(cornerRadius: 13))
        .frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
    }

    private func sticker(_ emoji: String, caption: String, tilt: Double, outgoing: Bool = false) -> some View {
        VStack(spacing: -1) {
            Text(emoji).font(.system(size: 46))
                .shadow(color: .white, radius: 2)
            Text(caption)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(0.8)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(.white, in: Capsule())
        }
        .foregroundStyle(ink)
        .rotationEffect(.degrees(tilt))
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption) sticker")
    }
}
