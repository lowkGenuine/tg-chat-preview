import Foundation
import Postbox
import TelegramCore

enum DemoMessages {
    static let channelId = PeerId(namespace: Namespaces.Peer.CloudChannel, id: ._internalFromInt64Value(100))
    static let senderId = PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(101))

    private static let posts = [
        (
            "Mr.SEO’s biceps file for independence",
            "Each arm now has its own press office. His left bicep declined to comment, citing leg day.\n\nA spokesperson says the two arms will continue to share a dumbbell until their lawyers work out who gets weekends.\n\nThe right bicep has already opened a LinkedIn account. Its first post was about learning to let go."
        ),
        (
            "AI bubble raises $4B to study popping",
            "The seed round was led by a balloon. It called the company’s lack of revenue a pre-deflation milestone.\n\nThe pitch deck is written entirely in helium. Investors described the founder’s voice as a strong signal.\n\nAn analyst asked to see the runway. The CEO pointed toward an open window and said the market was looking up."
        ),
        (
            "Huang’s leather jacket gets its own GPU",
            "NVIDIA says the jacket now runs inference in both pockets. The zipper is sold separately.\n\nEarly benchmarks are promising, though the left sleeve still needs two power cables to show a weather forecast.\n\nA software update added a third pocket. Nobody at the keynote would say where it was."
        ),
        (
            "AI designers invent the square circle",
            "It took 11 agents, 700 prompts and one intern who clicked Corner Radius.\n\nThe team is now patenting the corner. The intern is currently waiting for an invitation to the design review.\n\nThe first customer asked for a triangle. Sales told them that would require the enterprise plan."
        ),
    ]

    static func messageId(peerId: PeerId, id: Int32) -> MessageId {
        return MessageId(peerId: peerId, namespace: Namespaces.Message.Cloud, id: id)
    }

    static func seed(_ transaction: Transaction, ownPeerId: PeerId, stickers: [TelegramMediaFile]) {
        let channel = TelegramChannel(
            id: channelId,
            accessHash: nil,
            title: "Signal & Noise",
            username: nil,
            photo: [],
            creationDate: Int32(Date().timeIntervalSince1970) - 600,
            version: 1,
            participationStatus: .member,
            info: .broadcast(TelegramChannelBroadcastInfo(flags: [])),
            flags: [],
            restrictionInfo: nil,
            adminRights: nil,
            bannedRights: nil,
            defaultBannedRights: nil,
            usernames: [],
            storiesHidden: nil,
            nameColor: nil,
            backgroundEmojiId: nil,
            profileColor: nil,
            profileBackgroundEmojiId: nil,
            emojiStatus: nil,
            approximateBoostLevel: nil,
            subscriptionUntilDate: nil,
            verificationIconFileId: nil,
            sendPaidMessageStars: nil,
            linkedMonoforumId: nil
        )
        transaction.updatePeersInternal([channel, user(id: ownPeerId, name: "Sam"), user(id: senderId, name: "Alex")], update: { _, updated in updated })
        transaction.updatePeerCachedData(peerIds: [channelId], update: { _, current in current ?? CachedChannelData() })
        for (index, post) in posts.enumerated() {
            let id = Int32(index + 1)
            let title = MessageTextEntity(range: 0 ..< post.0.utf16.count, type: .Bold)
            insert(transaction, id: messageId(peerId: channelId, id: id), authorId: channelId, age: 310 - 45 * id, text: post.0 + "\n\n" + post.1, incoming: true, attributes: [TextEntitiesMessageAttribute(entities: [title])])
        }
        insert(transaction, id: messageId(peerId: senderId, id: 1), authorId: senderId, age: 130, text: "this channel is unhinged", incoming: true)
        for (index, sticker) in stickers.enumerated() {
            let incoming = index == 0
            let id = Int32(index + 2)
            insert(transaction, id: messageId(peerId: senderId, id: id), authorId: incoming ? senderId : ownPeerId, age: 120 - id, text: "", incoming: incoming, media: [sticker])
        }
        insert(transaction, id: messageId(peerId: senderId, id: 4), authorId: ownPeerId, age: 45, text: "the jacket has an earnings call tomorrow", incoming: false)

        for peerId in [channelId, senderId] {
            transaction.updatePeerChatListInclusion(peerId, inclusion: .ifHasMessagesOrOneOf(groupId: .root, pinningIndex: nil, minTimestamp: nil))
            transaction.removeHole(peerId: peerId, threadId: nil, namespace: Namespaces.Message.Cloud, space: .everywhere, range: 1 ... (Int32.max - 1))
            transaction.resetIncomingReadStates([peerId: [
                Namespaces.Message.Cloud: .idBased(maxIncomingReadId: 4, maxOutgoingReadId: 4, maxKnownId: 4, count: 0, markedUnread: false)
            ]])
        }
    }

    static func loadStickers(mediaBox: MediaBox) -> [TelegramMediaFile] {
        let assets = [("DemoHandWave", "👋"), ("DemoSparkles", "✨")]
        return assets.enumerated().map { index, asset in
            guard let url = Bundle.main.url(forResource: asset.0, withExtension: "tgs"), let data = try? Data(contentsOf: url) else {
                preconditionFailure("Missing Telegram sticker asset \(asset.0)")
            }
            let id = Int64(104 + index)
            let resource = LocalFileMediaResource(fileId: id, size: Int64(data.count))
            mediaBox.storeResourceData(resource.id, data: data, synchronous: true)
            return TelegramMediaFile(
                fileId: MediaId(namespace: Namespaces.Media.CloudFile, id: id),
                partialReference: nil,
                resource: resource,
                previewRepresentations: [],
                videoThumbnails: [],
                immediateThumbnailData: nil,
                mimeType: "application/x-tgsticker",
                size: Int64(data.count),
                attributes: [.FileName(fileName: "\(asset.0).tgs"), .Sticker(displayText: asset.1, packReference: nil, maskData: nil), .Animated, .ImageSize(size: PixelDimensions(width: 512, height: 512))],
                alternativeRepresentations: []
            )
        }
    }

    static func insert(_ transaction: Transaction, id: MessageId, authorId: PeerId, age: Int32, text: String, incoming: Bool, attributes: [MessageAttribute] = [], media: [Media] = []) {
        let timestamp = Int32(Date().timeIntervalSince1970) - age
        let message = StoreMessage(id: .Id(id), customStableId: nil, globallyUniqueId: nil, groupingKey: nil, threadId: nil, timestamp: timestamp, flags: incoming ? [.Incoming] : [], tags: [], globalTags: [], localTags: [], forwardInfo: nil, authorId: authorId, text: text, attributes: attributes, media: media)
        let _ = transaction.addMessages([message], location: .UpperHistoryBlock)
    }

    private static func user(id: PeerId, name: String) -> TelegramUser {
        return TelegramUser(id: id, accessHash: nil, firstName: name, lastName: nil, username: nil, phone: nil, photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil)
    }
}
