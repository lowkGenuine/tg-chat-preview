import Foundation
import Postbox
import TelegramCore

enum DemoMessages {
    static let channelId = PeerId(namespace: Namespaces.Peer.CloudChannel, id: ._internalFromInt64Value(100))
    static let senderId = PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(101))

    static let outgoingChatMessageId: Int32 = 3
    static let incomingChatMessageId: Int32 = 4

    private static let posts: [(title: String, text: String, imageAsset: String)] = [
        (
            "Telegram enters its glass era",
            "The latest iOS update gives chat controls a glass finish. The newsroom is testing how it feels during a week of everyday messaging.",
            "DemoPostClassic"
        ),
        (
            "A closer look at Liquid Glass",
            "The same buttons are still where you expect them. The big change is how the glass picks up color from the chat underneath.",
            "DemoPostRegular"
        ),
        (
            "The CEO sets a new benchmark",
            "His biceps now grow faster than the fanbase. We asked for the latest numbers, but he was in the middle of a set.",
            "DemoPostMuscular"
        ),
        (
            "The sticker desk weighs in",
            "After a week with the update, the team reached a verdict. They sent two stickers and immediately went back to chatting.",
            "DemoPostChubby"
        ),
    ]

    static func messageId(peerId: PeerId, id: Int32) -> MessageId {
        return MessageId(peerId: peerId, namespace: Namespaces.Message.Cloud, id: id)
    }

    static func seed(_ transaction: Transaction, ownPeerId: PeerId, stickers: [TelegramMediaFile], postImages: [TelegramMediaImage]) {
        let channel = TelegramChannel(
            id: channelId,
            accessHash: nil,
            title: "Another news",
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
        transaction.updatePeerCachedData(peerIds: [channelId], update: { _, current in
            let channelData = (current as? CachedChannelData) ?? CachedChannelData()
            return channelData.withUpdatedParticipantsSummary(channelData.participantsSummary.withUpdatedMemberCount(12_846))
        })
        for (index, (post, image)) in zip(posts, postImages).enumerated() {
            let id = Int32(index + 1)
            let title = MessageTextEntity(range: 0 ..< post.title.utf16.count, type: .Bold)
            insert(transaction, id: messageId(peerId: channelId, id: id), authorId: channelId,
                   age: 310 - 45 * id, text: post.title + "\n\n" + post.text, incoming: true,
                   attributes: [TextEntitiesMessageAttribute(entities: [title])], media: [image])
        }
        for (index, sticker) in stickers.enumerated() {
            let incoming = index == 0
            let id = Int32(index + 1)
            insert(transaction, id: messageId(peerId: senderId, id: id), authorId: incoming ? senderId : ownPeerId,
                   age: 120 - id, text: "", incoming: incoming, media: [sticker])
        }
        insert(transaction, id: messageId(peerId: senderId, id: outgoingChatMessageId), authorId: ownPeerId,
               age: 45, text: "yoo dude i love liquid glass in telegram", incoming: false)

        for (peerId, lastMessageId) in [(channelId, Int32(posts.count)), (senderId, outgoingChatMessageId)] {
            transaction.updatePeerChatListInclusion(peerId, inclusion: .ifHasMessagesOrOneOf(groupId: .root, pinningIndex: nil, minTimestamp: nil))
            transaction.removeHole(peerId: peerId, threadId: nil, namespace: Namespaces.Message.Cloud, space: .everywhere, range: 1 ... (Int32.max - 1))
            transaction.resetIncomingReadStates([peerId: [
                Namespaces.Message.Cloud: .idBased(maxIncomingReadId: lastMessageId, maxOutgoingReadId: lastMessageId, maxKnownId: lastMessageId, count: 0, markedUnread: false)
            ]])
        }
    }

    static func loadPostImages(mediaBox: MediaBox) -> [TelegramMediaImage] {
        return posts.enumerated().map { index, post in
            guard let url = Bundle.main.url(forResource: post.imageAsset, withExtension: "png"),
                  let data = try? Data(contentsOf: url) else {
                preconditionFailure("Missing Telegram post image \(post.imageAsset)")
            }
            let id = Int64(200 + index)
            let resource = LocalFileMediaResource(fileId: id, size: Int64(data.count))
            mediaBox.storeResourceData(resource.id, data: data, synchronous: true)
            let representation = TelegramMediaImageRepresentation(
                dimensions: PixelDimensions(width: 192, height: 192),
                resource: resource, progressiveSizes: [], immediateThumbnailData: nil, hasVideo: false, isPersonal: false
            )
            return TelegramMediaImage(
                imageId: MediaId(namespace: Namespaces.Media.LocalImage, id: id),
                representations: [representation], immediateThumbnailData: nil, emojiMarkup: nil,
                reference: nil, partialReference: nil, flags: []
            )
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
