import AccountContext
import ChatMessageNotificationItem
import ContextControllerImpl
import ContextUI
import Display
import HarnessAppContext
import NavigationBarNode
import Postbox
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUI
import UIKit

@main
public final class NotificationPreviewAppDelegate: NSObject, UIApplicationDelegate {
    public func application(
        _ application: UIApplication,
        configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default", sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

private final class DemoStatusBarHost: StatusBarHost {
    weak var scene: UIWindowScene?
    var statusBarFrame: CGRect { self.scene?.statusBarManager?.statusBarFrame ?? .zero }
    var keyboardWindow: UIWindow? { nil }
    var keyboardView: UIView? { nil }
    var isApplicationInForeground: Bool { self.scene?.activationState != .background }
}

@objc(NotificationPreviewSceneDelegate)
public final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    public var window: UIWindow?
    private var displayWindow: Window1?
    private var statusBarHost: DemoStatusBarHost?
    private var accountLoad: Disposable?
    private let channelReady = MetaDisposable()
    private var messageLoad = MetaDisposable()
    private var messageTimer: Foundation.Timer?
    private let temporaryDirectory = URL(fileURLWithPath: NSTemporaryDirectory())

    public func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else {
            return
        }
        let (window, hostView) = nativeWindowHostView()
        window.windowScene = scene
        let statusBarHost = DemoStatusBarHost()
        statusBarHost.scene = scene
        let displayWindow = Window1(hostView: hostView, statusBarHost: statusBarHost)
        self.window = window
        self.displayWindow = displayWindow
        self.statusBarHost = statusBarHost
        window.makeKeyAndVisible()

        defaultNavigationBarImpl = { NavigationBarNode(presentationData: $0) }
        makeContextControllerImpl = { context, presentationData, configuration, recognizer, gesture, legacy, disableScreenshots, hideReactionPanelTail in
            return ContextControllerImpl(
                context: context, presentationData: presentationData, configuration: configuration,
                recognizer: recognizer, gesture: gesture, workaroundUseLegacyImplementation: legacy,
                disableScreenshots: disableScreenshots, hideReactionPanelTail: hideReactionPanelTail
            )
        }
        makeContextControllerActionsStackNodeImpl = { context, getController, requestDismiss, requestUpdate in
            return ContextControllerActionsStackNodeImpl(
                context: context, getController: getController, requestDismiss: requestDismiss, requestUpdate: requestUpdate
            )
        }
        makeContextControllerActionsListStackItemImpl = { id, items, reactionItems, previewReaction, tip, tipSignal, dismissed in
            return ContextControllerActionsListStackItem(
                id: id, items: items, reactionItems: reactionItems, previewReaction: previewReaction, tip: tip,
                tipSignal: tipSignal, dismissed: dismissed
            )
        }

        TempBox.initializeShared(basePath: NSTemporaryDirectory(), processType: "notification-preview", launchSpecificId: Int64.random(in: 1 ... Int64.max))
        let load = HarnessAccount.make()
        |> mapToSignal { harness in
            let account = harness.account
            let accountManager = harness.accountManager
            let mediaBox = account.postbox.mediaBox
            mediaBox.fetchCachedResourceRepresentation = { [weak account] resource, representation in
                guard let account else {
                    return .complete()
                }
                return fetchCachedResourceRepresentation(account: account, resource: resource, representation: representation)
            }
            accountManager.mediaBox.fetchCachedResourceRepresentation = { [weak accountManager] resource, representation in
                guard let accountManager else {
                    return .complete()
                }
                return fetchCachedSharedResourceRepresentation(accountManager: accountManager, resource: resource, representation: representation)
            }
            // The native renderer reads its bundled pattern through the wallpaper's media resource.
            if case let .file(pattern) = defaultPresentationData().chatWallpaper {
                guard let url = Bundle.main.url(forResource: pattern.slug, withExtension: "tgv"),
                      let data = try? Data(contentsOf: url) else {
                    preconditionFailure("Missing Telegram's default wallpaper pattern")
                }
                mediaBox.storeResourceData(pattern.file.resource.id, data: data, synchronous: true)
                accountManager.mediaBox.storeResourceData(pattern.file.resource.id, data: data, synchronous: true)
            }
            let stickers = DemoMessages.loadStickers(mediaBox: mediaBox)
            let postImages = DemoMessages.loadPostImages(mediaBox: mediaBox)
            return harness.account.postbox.transaction { transaction -> HarnessAccount in
                DemoMessages.seed(transaction, ownPeerId: harness.account.peerId, stickers: stickers, postImages: postImages)
                return harness
            }
        }
        self.accountLoad = (load |> deliverOnMainQueue).start(next: { [weak self, weak displayWindow] harness in
            guard let self, let displayWindow else {
                return
            }
            let context = HarnessAccountContext(account: harness, settings: HarnessSettings())
            guard let sharedContext = context.sharedContext as? HarnessSharedAccountContext else {
                return
            }
            sharedContext.demoWindow = displayWindow
            sharedContext.demoMediaManager = MediaManagerImpl(
                accountManager: sharedContext.accountManager,
                inForeground: sharedContext.applicationBindings.applicationInForeground,
                presentationData: sharedContext.presentationData
            )
            let presentationData = sharedContext.currentPresentationData.with { $0 }
            let navigation = NavigationController(mode: .automaticMasterDetail, theme: NavigationControllerTheme(presentationTheme: presentationData.theme))
            navigation.statusBarHost = displayWindow.statusBarHost
            let channel = ChatControllerImpl(
                context: context,
                chatLocation: .peer(id: DemoMessages.channelId),
                subject: .message(id: .id(DemoMessages.messageId(peerId: DemoMessages.channelId, id: 1)), highlight: nil, timecode: nil, setupReply: false)
            )
            let notifications = NotificationContainerController(context: context)
            navigation.globalOverlayControllersUpdated = { [weak navigation, weak notifications] in
                notifications?.updateIsTemporaryHidden(navigation?.globalOverlayControllers.contains(where: { $0 is ContextController }) ?? false)
            }
            navigation.setViewControllers([channel], animated: false)
            displayWindow.viewController = navigation
            displayWindow.topLevelOverlayControllers = [notifications]
            self.listen(context: context, navigation: navigation, notifications: notifications, channel: channel)
            self.channelReady.set((channel.ready.get() |> filter { $0 } |> take(1) |> deliverOnMainQueue).start(next: { [weak self] _ in
                self?.writeEvent("ready")
            }))
        })
    }

    private func listen(
        context: HarnessAccountContext, navigation: NavigationController,
        notifications: NotificationContainerController, channel: ChatControllerImpl
    ) {
        let command = self.temporaryDirectory.appendingPathComponent("incoming-message")
        self.messageTimer = Foundation.Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self, weak navigation, weak notifications, weak channel] _ in
            guard let self, let navigation, let notifications, let channel else {
                return
            }
            if navigation.globalOverlayControllers.contains(where: { $0 is ContextController && $0.isNodeLoaded && $0.view.window != nil }) {
                self.writeEvent("preview-shown")
            }
            guard FileManager.default.fileExists(atPath: command.path) else {
                return
            }
            try? FileManager.default.removeItem(at: command)
            let messageId = DemoMessages.messageId(peerId: DemoMessages.senderId, id: DemoMessages.incomingChatMessageId)
            let load = context.account.postbox.transaction { transaction -> Message? in
                DemoMessages.insert(transaction, id: messageId, authorId: DemoMessages.senderId, age: 0, text: "have you seen Mr. CEO’s muscles? they grow faster than his fanbase", incoming: true)
                transaction.resetIncomingReadStates([DemoMessages.senderId: [
                    Namespaces.Message.Cloud: .idBased(maxIncomingReadId: DemoMessages.outgoingChatMessageId, maxOutgoingReadId: DemoMessages.outgoingChatMessageId, maxKnownId: messageId.id, count: 1, markedUnread: false)
                ]])
                return transaction.getMessage(messageId)
            }
            self.messageLoad.set((load |> deliverOnMainQueue).start(next: { [weak self] message in
                guard let self, let message else {
                    return
                }
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                let location: ChatLocation = .peer(id: DemoMessages.senderId)
                notifications.enqueue(ChatMessageNotificationItem(
                    context: context, strings: presentationData.strings, dateTimeFormat: presentationData.dateTimeFormat,
                    nameDisplayOrder: presentationData.nameDisplayOrder, messages: [message], threadData: nil,
                    tapAction: { false },
                    expandAction: { _ in },
                    previewAction: { [weak self, weak navigation, weak channel] source, gesture, dismissed in
                        guard let self, let navigation, let channel, navigation.topViewController === channel else {
                            return false
                        }
                        let presented = presentChatNotificationPreview(
                            context: context, navigationController: navigation, chatLocation: location,
                            messageId: messageId, sourceNode: source, gesture: gesture,
                            dismissed: {
                                dismissed()
                                self.writeEvent(navigation.topViewController === channel ? "same-screen" : "screen-changed")
                            }
                        )
                        if presented {
                            self.writeEvent("preview")
                        }
                        return presented
                    }
                ))
                self.writeEvent("banner")
            }))
        }
    }

    private func writeEvent(_ name: String) {
        let file = self.temporaryDirectory.appendingPathComponent(name)
        try? Data().write(to: file)
    }
}

