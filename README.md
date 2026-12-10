# In-app notification preview for Telegram iOS

Long-press a new-message banner inside Telegram to see the conversation at the incoming message. The banner uses Telegram's `ContextGesture` and opens the standard `ContextController` with `ChatControllerImpl` in preview mode. Tap outside the preview to return to the same point in the current channel.

## Integrate with Telegram iOS

Apply the [Swift integration patch](Telegram-iOS/notification-chat-preview.patch) in the root of the Telegram iOS checkout.

```sh
python3 NativeDemo/install.py /path/to/Telegram-iOS
```

The CI build uses [TelegramMessenger/Telegram-iOS at `526846c6f355`](https://github.com/TelegramMessenger/Telegram-iOS/tree/526846c6f3554a951760faa1896064ea02d211fb). Use the [upstream Bazel instructions](https://github.com/TelegramMessenger/Telegram-iOS/blob/526846c6f3554a951760faa1896064ea02d211fb/README.md) to build the client with the patch. The integration connects the existing foreground notification to the same presenter called by the simulator target. Previewing leaves the unread state intact. Tap and swipe keep their existing behavior.

## Native simulator recording

[Record native notification preview](https://github.com/lowkGenuine/tg-chat-preview/actions/workflows/record-demo.yml) compiles TelegramUI using Telegram's Bazel build. The host extends `Tests/ComposerHarness` using the pattern from [tg-grouping](https://github.com/lowkGenuine/tg-grouping). It seeds a local Postbox with a broadcast channel, four fictional news posts, a chat and two sticker messages that use Telegram's bundled animation assets. The channel, banner, message bubbles, stickers and preview are rendered by the upstream Telegram code.

The recorder scrolls the channel, injects a foreground message, holds the native banner and dismisses the preview. It checks that Telegram presented a context controller and compares the channel frames before and after dismissal. A successful run publishes the video, screenshots and animation frame sheets in the `notification-long-press` artifact.

Telegram publishes the iOS client under [GNU GPL v2 or later](https://telegram.org/apps).
