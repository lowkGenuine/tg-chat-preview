import SwiftUI

struct NewsPost: Identifiable {
    let id: String
    let category: String
    let headline: String
    let story: String
    let glyph: String
    let color: UInt32
    let reaction: String
    let views: String

    static let edition = [
        Self(id: "muscles", category: "FITNESS", headline: "Mr.SEO’s biceps file for independence",
             story: "Each arm now has its own press office. His left bicep declined to comment, citing leg day.",
             glyph: "dumbbell.fill", color: 0x346951, reaction: "💪  842", views: "12.4K"),
        Self(id: "bubble", category: "MARKETS", headline: "AI bubble raises $4B to study popping",
             story: "The seed round was led by a balloon. It called the company’s lack of revenue a pre-deflation milestone.",
             glyph: "circle.hexagongrid.fill", color: 0x524582, reaction: "🫧  506", views: "8.9K"),
        Self(id: "huang", category: "HARDWARE", headline: "Huang’s leather jacket gets its own GPU",
             story: "NVIDIA says the jacket can now run inference in both pockets. The zipper is sold separately.",
             glyph: "cpu.fill", color: 0x694331, reaction: "🧥  713", views: "10.1K"),
        Self(id: "designers", category: "DESIGN", headline: "AI designers invent the square circle",
             story: "It took 11 agents, 700 prompts and one intern who clicked ‘corner radius’. The team is now patenting the corner.",
             glyph: "square.on.circle.fill", color: 0x264f68, reaction: "🫠  361", views: "6.7K")
    ]
}

struct ChannelView: View {
    let showNotification: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "waveform")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(accent, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Signal & Noise").font(.headline)
                    Text("18,410 subscribers").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button("Simulate Alex’s message", systemImage: "bell", action: showNotification)
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(accent)
                        .frame(width: 38, height: 38)
                        .background(accent.opacity(0.08), in: Circle())
                }
                .accessibilityLabel("Channel options")
            }
            .padding(.horizontal, 17)
            .padding(.vertical, 7)
            .background(.white)

            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    Text("Today")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .foregroundStyle(accent)
                        .background(.white.opacity(0.85), in: Capsule())
                        .frame(maxWidth: .infinity)

                    ForEach(NewsPost.edition) { post in
                        NewsCard(post: post)
                    }
                }
                .frame(maxWidth: 475)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("news-channel")
            .background { ChatWallpaper() }
        }
        .foregroundStyle(ink)
    }
}

struct NewsCard: View {
    let post: NewsPost

    private var coverColor: Color {
        Color(red: Double(post.color >> 16) / 255,
              green: Double((post.color >> 8) & 255) / 255,
              blue: Double(post.color & 255) / 255)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .leading) {
                coverColor
                Circle()
                    .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                    .frame(width: 188, height: 188)
                    .offset(x: 159)
                Circle()
                    .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                    .frame(width: 140, height: 140)
                    .offset(x: 183)
                Image(systemName: post.glyph)
                    .font(.system(size: 72, weight: .medium))
                    .rotationEffect(.degrees(-11))
                    .foregroundStyle(.white.opacity(0.91))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 33)
                Text(post.category)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .tracking(2.4)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.14), in: Capsule())
                    .padding(.leading, 14)
            }
            .frame(height: 107)
            .clipped()
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text(post.headline)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .accessibilityIdentifier("headline-\(post.id)")
                Text(post.story)
                    .font(.subheadline)
                    .foregroundStyle(ink.opacity(0.84))
                HStack {
                    Text(post.reaction)
                        .foregroundStyle(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(accent.opacity(0.09), in: Capsule())
                    Spacer()
                    Label(post.views, systemImage: "eye")
                        .foregroundStyle(.secondary)
                }
                .font(.caption2)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
