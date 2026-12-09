// SPDX-License-Identifier: GPL-2.0-or-later
// Adapted for this demo from Telegram iOS at 4334a025cfdfcbf10ed5d98d5f07914797e7c19f.
// See README for the original ContextGesture and NotificationItemSpring sources.

import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

enum ContextGestureTransition {
    case begin
    case update
    case ended
}

/// ContextGesture's 0.12 s validation and 0.2 s pressure animation.
/// The fixture uses a local display link without Telegram's AsyncDisplayKit list.
final class NotificationContextGesture: UIGestureRecognizer {
    var activationProgress: ((CGFloat, ContextGestureTransition) -> Void)?
    var activated: (() -> Void)?

    private var delayTimer: Timer?
    private var displayLink: CADisplayLink?
    private var validatedAt: CFTimeInterval?
    private var startingPoint = CGPoint.zero
    private var isTracking = false

    private final class DisplayTarget: NSObject {
        weak var owner: NotificationContextGesture?

        @objc func tick(_ link: CADisplayLink) {
            guard let owner else {
                link.invalidate()
                return
            }
            owner.advance(at: link.timestamp)
        }
    }

    override func reset() {
        super.reset()
        finishTracking()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard !isTracking, touches.count == 1, let touch = touches.first, touch.location(in: nil).x >= 8 else {
            state = .failed
            return
        }
        startingPoint = touch.location(in: view)
        isTracking = true
        let timer = Timer(timeInterval: 0.12, repeats: false) { [weak self] _ in
            self?.beginProgress()
        }
        delayTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        guard state == .possible, let point = touches.first?.location(in: view) else { return }
        if hypot(point.x - startingPoint.x, point.y - startingPoint.y) > 14 {
            finishTracking()
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        finishTracking()
        state = state == .began ? .ended : .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        finishTracking()
        state = state == .began ? .cancelled : .failed
    }

    private func beginProgress() {
        guard isTracking, state == .possible else { return }
        validatedAt = CACurrentMediaTime()
        activationProgress?(0, .begin)
        let target = DisplayTarget()
        target.owner = self
        let link = CADisplayLink(target: target, selector: #selector(DisplayTarget.tick(_:)))
        displayLink = link
        link.add(to: .main, forMode: .common)
    }

    private func advance(at timestamp: CFTimeInterval) {
        guard let validatedAt, state == .possible else { return }
        let progress = min(1, max(0, (timestamp - validatedAt) / 0.2))
        activationProgress?(progress, .update)
        if progress == 1 {
            displayLink?.invalidate()
            state = .began
            activated?()
        }
    }

    private func finishTracking() {
        delayTimer?.invalidate()
        displayLink?.invalidate()
        delayTimer = nil
        displayLink = nil
        isTracking = false
        if validatedAt != nil {
            validatedAt = nil
            activationProgress?(0, .ended)
        }
    }
}

struct NotificationGestureView: UIViewRepresentable {
    let open: () -> Void
    let update: (CGFloat, ContextGestureTransition) -> Void

    final class Surface: UIView {
        let press = NotificationContextGesture(target: nil, action: nil)
        var open: (() -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            addGestureRecognizer(press)
            isAccessibilityElement = true
            accessibilityTraits = [.button]
            accessibilityLabel = "Alex, \(DemoScript.message)"
            accessibilityHint = "Press and hold to preview the chat."
            accessibilityIdentifier = "new-message-notification"
        }

        required init?(coder: NSCoder) { nil }

        override func accessibilityActivate() -> Bool {
            open?()
            return true
        }
    }

    func makeUIView(context: Context) -> Surface { Surface(frame: .zero) }

    func updateUIView(_ surface: Surface, context: Context) {
        surface.open = open
        surface.press.activated = open
        surface.press.activationProgress = update
    }
}

// NotificationItemContainerNode's damping/response pairs for scale and travel.
let notificationBannerAnimation = Animation.spring(response: 0.62832, dampingFraction: 0.63333)
let notificationChatPreviewAnimation = Animation.spring(response: 0.48669, dampingFraction: 0.62275)
