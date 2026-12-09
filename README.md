# Notification chat preview for iOS

Read the fictional **Signal & Noise** channel. When Alex’s in-app notification appears, press and hold it to open the conversation over the channel. The preview has its own scrollable history, stickers, a reply field, send options, and a Photos picker. Close it to continue from the same place in the channel.

The demo ships with scripted messages and keeps replies and selected photos in memory. It runs locally on the simulator without an account or credentials.

The [Record iOS demo](https://github.com/lowkGenuine/tg-chat-preview/actions/workflows/record-demo.yml) workflow runs the scenario with XCUITest and records the simulator display. Download the `notification-chat-preview` artifact for the MP4.

## Telegram iOS sources

This Swift demo uses the context gesture and notification spring from [Telegram iOS at `4334a025cfdf`](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f). The demo adapts those components to run outside Telegram’s account and rendering stack. Telegram publishes the iOS client under [GNU GPL v2 or later](https://telegram.org/apps).

- [ContextGesture.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/Display/Source/ContextGesture.swift) drives the press progress and activation.
- [NotificationItemContainerNode.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Sources/NotificationItemContainerNode.swift) provides the banner spring.
- [ChatListController.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/ChatListUI/Sources/ChatListController.swift) provides the chat preview presentation pattern.
