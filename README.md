# Notification chat preview for Telegram iOS

Press and hold a new-message banner inside the app. A chat opens above the current screen using Telegram’s existing context-controller transition. The channel stays mounted while you read history, type a reply, open send options, or attach media.

## Telegram iOS integration

[Apply the Swift patch](Telegram-iOS/notification-chat-preview.patch) to [TelegramMessenger/Telegram-iOS at `4334a025cfdf`](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f):

```sh
git apply --check /path/to/notification-chat-preview.patch
git apply /path/to/notification-chat-preview.patch
```

The foreground notification queue passes the long press from its native `ContextGesture` to `ContextController`. The latter hosts the standard `ChatControllerImpl`, including Telegram’s real history and composer. The patch also keeps the preview above the keyboard and places the native media picker above it. Taps and notification swipes continue through their existing paths. Secret chats and Telegram’s service-code peer keep their existing handling.

Build the patched client using the [upstream instructions](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/README.md). To verify the live path, open a channel, receive a message from another account, hold the in-app banner, and reply or open the attachment picker. Dismiss the preview to check the original scroll position.

## Recorded scenario

The [Record iOS demo](https://github.com/lowkGenuine/tg-chat-preview/actions/workflows/record-demo.yml) workflow builds a standalone Swift fixture and records a real XCUITest session on an iPhone 16 Pro simulator. Download the `notification-chat-preview` artifact for the MP4.

The fixture uses local scripted news, stickers, Alex’s message, and the reply. Its gesture timing and banner spring parameters are adapted from [ContextGesture.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/Display/Source/ContextGesture.swift) and [NotificationItemContainerNode.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Sources/NotificationItemContainerNode.swift). The full Telegram client and account are separate from this recording.

Telegram publishes the iOS client under [GNU GPL v2 or later](https://telegram.org/apps).
