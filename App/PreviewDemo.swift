import PhotosUI
import SwiftUI

@main
struct PreviewDemo: App {
    var body: some Scene {
        WindowGroup {
            DemoScreen()
                .preferredColorScheme(.light)
        }
    }
}

enum DemoScript {
    static let message = "have you seen MR.SEO's muscles??? they grow faster than his fanbase"
    static let reply = "YEAHH dude his physique is insane.."
    static let recording = ProcessInfo.processInfo.arguments.contains("--record-demo")

    static func markReady() {
        guard recording else { return }
        let documents = URL.documentsDirectory
        try? FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        try? Data().write(to: documents.appending(path: "recording-ready"), options: .atomic)
    }
}

let ink = Color(red: 0.10, green: 0.17, blue: 0.23)
let accent = Color(red: 0.03, green: 0.40, blue: 0.37)
let paper = Color(red: 0.95, green: 0.96, blue: 0.93)

struct DemoScreen: View {
    @State private var showsNotification = false
    @State private var showsChat = false
    @State private var pressProgress = CGFloat.zero
    @State private var drafts = ""
    @State private var replies: [Reply] = []

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                ChannelView(showNotification: deliver)
                    .allowsHitTesting(!showsChat)
                    .accessibilityHidden(showsChat)

                if showsNotification {
                    NotificationBanner(progress: pressProgress) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        pressProgress = 0
                        withAnimation(notificationChatPreviewAnimation) {
                            showsNotification = false
                            showsChat = true
                        }
                    } update: { progress, transition in
                        switch transition {
                        case .begin, .update:
                            pressProgress = progress
                        case .ended:
                            withAnimation(.easeOut(duration: 0.18)) { pressProgress = 0 }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                    .zIndex(1)
                }

                if showsChat {
                    Rectangle()
                        .fill(.thinMaterial)
                        .overlay(.black.opacity(0.20))
                        .ignoresSafeArea()
                        .onTapGesture(perform: close)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                        .zIndex(2)

                    ConversationView(draft: $drafts, replies: $replies, close: close)
                        .frame(maxWidth: 420)
                        .frame(height: min(460, max(180, geometry.size.height - 46)))
                        .padding(.horizontal, 15)
                        .padding(.top, min(76, max(12, (geometry.size.height - 460) / 3)))
                        .transition(.scale(scale: 0.84, anchor: .top).combined(with: .opacity))
                        .zIndex(3)
                }
            }
        }
        .background(paper.ignoresSafeArea())
        .task {
            DemoScript.markReady()
            do {
                try await Task.sleep(for: .seconds(DemoScript.recording ? 8 : 6))
                deliver()
            } catch {}
        }
    }

    private func deliver() {
        guard !showsChat, !showsNotification else { return }
        withAnimation(notificationBannerAnimation) {
            showsNotification = true
        }
    }

    private func close() {
        withAnimation(notificationChatPreviewAnimation) { showsChat = false }
    }
}

struct NotificationBanner: View {
    let progress: CGFloat
    let open: () -> Void
    let update: (CGFloat, ContextGestureTransition) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Avatar(size: 39)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("Alex").font(.subheadline.weight(.bold))
                    Spacer()
                    Text("now").font(.caption).foregroundStyle(.secondary)
                }
                Text(DemoScript.message)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .padding(.vertical, 1)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(.white.opacity(0.65))
                .allowsHitTesting(false)
        }
        .shadow(color: ink.opacity(0.23), radius: 21, x: 0, y: 7)
        .accessibilityHidden(true)
        .overlay {
            NotificationGestureView(open: open, update: update)
        }
        .scaleEffect(1 - 0.065 * progress)
    }
}

struct Avatar: View {
    var size: CGFloat

    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(red: 0.94, green: 0.63, blue: 0.34), Color(red: 0.76, green: 0.31, blue: 0.23)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Text("A").font(.system(size: size * 0.45, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct ChatWallpaper: View {
    var body: some View {
        Canvas { context, size in
            for row in 0...Int(size.height / 39) {
                for column in 0...Int(size.width / 47) {
                    let x = Double(column) * 47 + Double(row % 2) * 22 + 7
                    let y = Double(row) * 39 + 10
                    let radius: Double = (row + column) % 4 == 0 ? 4 : 1.5
                    let dot = CGRect(x: x, y: y, width: radius * 2, height: radius * 2)
                    context.stroke(Path(ellipseIn: dot), with: .color(accent.opacity(0.12)), lineWidth: 1)
                }
            }
        }
        .background(Color(red: 0.87, green: 0.94, blue: 0.91))
        .accessibilityHidden(true)
    }
}
