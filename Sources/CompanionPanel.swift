import AppKit

final class CompanionPanel: NSPanel, NSWindowDelegate {
    private let sprite = SpriteView()
    private var sprites: SpriteSheet
    private var preset: SizePreset
    private var timer: Timer?
    private var action = Action.idle
    private var variant = 0
    private var nextGrooming = 0
    private var catActivities: [Action] = []
    private var travel: Travel?
    private var frameIndex = 0
    private var idleLoops = 1
    private var home: CGPoint = .zero
    private var grabOffset: CGPoint?

    init(sheet: SpriteSheet, preset: SizePreset, screen: NSScreen) {
        sprites = sheet
        self.preset = preset
        let size = preset.windowSize
        let area = screen.visibleFrame
        let inset = (size.height / 3).rounded()
        let origin = CGPoint(x: area.maxX - size.width - inset, y: area.minY + inset)
        super.init(contentRect: CGRect(origin: origin, size: size),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenNone, .stationary, .ignoresCycle]
        contentView = sprite
        sprite.image = sheet.image(for: .idle, frame: 0)
        home = frame.origin
        delegate = self
    }

    func changeCharacter(to newSheet: SpriteSheet) {
        sprites = newSheet
        nextGrooming = 0
        catActivities.removeAll()
        returnToIdle()
    }

    func resize(to newPreset: SizePreset) {
        preset = newPreset
        updateLayout()
    }

    func updateLayout() {
        guard let display = screen ?? NSScreen.main else { return }
        let size = preset.windowSize
        let origin = CGPoint(x: frame.midX - size.width / 2, y: frame.minY)
        setFrame(CGRect(origin: origin, size: size), display: false)
        place(at: origin, on: display)
        home = frame.origin
        returnToIdle()
    }

    private func place(at origin: CGPoint, on display: NSScreen) {
        let area = display.visibleFrame
        let x = min(max(origin.x, area.minX), area.maxX - frame.width)
        let y = min(max(origin.y, area.minY), area.maxY - frame.height)
        setFrameOrigin(CGPoint(x: x.rounded(), y: y.rounded()))
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: beginDrag(at: event.locationInWindow)
        case .leftMouseDragged: drag(to: NSEvent.mouseLocation)
        case .leftMouseUp: endDrag(at: NSEvent.mouseLocation)
        default:
            super.sendEvent(event)
        }
    }

    func beginDrag(at offset: CGPoint) {
        grabOffset = offset
        timer?.invalidate()
    }

    func drag(to pointer: CGPoint) {
        guard let grabOffset else { return }
        // Let the sprite straddle two screens until the mouse is released.
        setFrameOrigin(CGPoint(x: (pointer.x - grabOffset.x).rounded(),
                               y: (pointer.y - grabOffset.y).rounded()))
    }

    func endDrag(at pointer: CGPoint) {
        guard grabOffset != nil else { return }
        drag(to: pointer)
        grabOffset = nil
        let target = NSScreen.screens.first { $0.frame.contains(pointer) }
        if let display = target ?? screen ?? NSScreen.main {
            place(at: frame.origin, on: display)
        }
        home = frame.origin
        returnToIdle()
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        returnToIdle()
    }

    private func returnToIdle() {
        timer?.invalidate()
        action = .idle
        frameIndex = 0
        travel = nil
        idleLoops = sprites.isCat ? 1 : Int.random(in: 1...4)
        renderFrame()
    }

    private var frameDuration: TimeInterval {
        if travel != nil { return Travel.tickDuration }
        let duration = action.durations[frameIndex]
        return sprites.isCat && action == .idle ? duration * 0.6 : duration
    }

    private func renderFrame() {
        sprite.image = sprites.image(for: action, frame: frameIndex, variant: variant)
        guard grabOffset == nil, occlusionState.contains(.visible) else { return }
        timer = Timer.scheduledTimer(timeInterval: frameDuration, target: self,
                                     selector: #selector(advance), userInfo: nil, repeats: false)
    }

    @objc private func advance() {
        if var trip = travel, let display = screen {
            trip.tick += 1
            place(at: trip.position, on: display)
            if trip.tick < trip.totalTicks {
                travel = trip
                action = trip.action
                frameIndex = trip.frameIndex
                renderFrame()
            } else if sprites.isCat {
                travel = nil
                beginCatActivity()
                renderFrame()
            } else {
                returnToIdle()
            }
            return
        }
        frameIndex += 1
        if frameIndex == action.durations.count {
            frameIndex = 0
            if action != .idle {
                returnToIdle()
                return
            }
            idleLoops -= 1
            if idleLoops <= 0 {
                chooseAction()
            }
        }
        renderFrame()
    }

    private func chooseAction() {
        // Stay near the last drop point and let the pointer catch up for a drag.
        guard !frame.contains(NSEvent.mouseLocation), let display = screen else { return }
        if sprites.isCat {
            if !catActivities.isEmpty && catActivities.count % 2 == 0 {
                beginCatActivity()
                return
            }
        } else if Bool.random() {
            action = sprites.gestures.randomElement()!
            return
        }
        let trip = Travel(from: frame, home: home, area: display.visibleFrame, isCat: sprites.isCat)
        variant = 0
        action = trip.action
        frameIndex = trip.frameIndex
        travel = trip
    }

    private func beginCatActivity() {
        if catActivities.isEmpty {
            // Spread nine grooming turns across twenty activities without repeating one pose.
            let first: [Action] = [.stretch, .roll, .busy]
            let rest: [Action] = [.glance, .jump, .wave, .busy, .stretch, .roll, .glance,
                                  [.shrug, .sigh, .look].randomElement()!]
            for (index, other) in (first.shuffled() + rest.shuffled()).enumerated() {
                if index < 9 { catActivities.append(.groom) }
                catActivities.append(other)
            }
        }
        action = catActivities.removeFirst()
        frameIndex = 0
        if action == .groom {
            variant = nextGrooming
            nextGrooming = (nextGrooming + 1) % sprites.groomingCount
        } else {
            variant = Int.random(in: 0...1)
        }
    }
}
