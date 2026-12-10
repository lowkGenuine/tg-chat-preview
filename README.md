# Notification chat preview for Telegram iOS

Press and hold a new-message banner inside the app. A preview opens above the current screen using Telegram’s context transition. Dismiss it to continue reading from the same place in the channel.

## Telegram iOS integration

[Apply the Swift patch](Telegram-iOS/notification-chat-preview.patch) to [TelegramMessenger/Telegram-iOS at `4334a025cfdf`](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f):

```sh
git apply --check /path/to/notification-chat-preview.patch
git apply /path/to/notification-chat-preview.patch
```

The foreground notification passes Telegram’s native `ContextGesture` to `ContextController`, which hosts the chat in its existing preview mode. The chat is anchored to the incoming message and opening the preview leaves the conversation’s unread state intact. Tap and swipe retain their existing notification actions. Secret chats and Telegram’s service-code peer retain their existing handling.

Build the patched client using the [upstream instructions](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/README.md). To verify the live path, open a channel, receive a message from another account, hold the in-app banner, and close the preview. Check that the original channel remains at the same scroll position.

## Recorded scenario

The [Record iOS demo](https://github.com/lowkGenuine/tg-chat-preview/actions/workflows/record-demo.yml) workflow builds a standalone Swift fixture and records an XCUITest session on an iPhone 16 Pro simulator. Download the `notification-chat-preview` artifact for the MP4.

The fixture uses local scripted news, stickers, and Alex’s message. Its press timing and spring parameters come from [ContextGesture.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/Display/Source/ContextGesture.swift) and [NotificationItemContainerNode.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Sources/NotificationItemContainerNode.swift).

Telegram publishes the iOS client under [GNU GPL v2 or later](https://telegram.org/apps).
