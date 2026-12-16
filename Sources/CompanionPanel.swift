import AppKit

final class CompanionPanel: NSPanel, NSWindowDelegate {
    private let sprite = SpriteView()
    private var sprites: SpriteSheet
    private var preset: SizePreset
    private var timer: Timer?
    private var action = Action.idle
    private var frameIndex = 0
    private var idleLoops = 1
    private var strideX: CGFloat = 0
    private var homeX: CGFloat = 0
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
        sprite.image = sheet[.idle, 0]
        homeX = frame.minX
        delegate = self
    }

    func changeCharacter(to newSheet: SpriteSheet) {
        sprites = newSheet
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
        homeX = frame.minX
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
        homeX = frame.minX
        returnToIdle()
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        returnToIdle()
    }

    private func returnToIdle() {
        timer?.invalidate()
        action = .idle
        frameIndex = 0
        strideX = 0
        idleLoops = Int.random(in: 1...4)
        renderFrame()
    }

    private func renderFrame() {
        sprite.image = sprites[action, frameIndex]
        guard grabOffset == nil, occlusionState.contains(.visible) else { return }
        timer = Timer.scheduledTimer(timeInterval: action.durations[frameIndex], target: self,
                                     selector: #selector(advance), userInfo: nil, repeats: false)
    }

    @objc private func advance() {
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
        if strideX != 0, let display = screen {
            place(at: CGPoint(x: frame.minX + strideX, y: frame.minY), on: display)
        }
        renderFrame()
    }

    private func chooseAction() {
        // Stay near the last drop point and let the pointer catch up for a drag.
        guard !frame.contains(NSEvent.mouseLocation), let display = screen else { return }
        let gestures: [Action] = [.wave, .jump, .shrug, .think, .look, .sigh]
        if Bool.random() {
            action = gestures.randomElement()!
            return
        }
        let distance = frame.height * CGFloat.random(in: 0.8...1.6)
        let range = frame.height * 2.5
        let area = display.visibleFrame
        let left = max(homeX - range, area.minX)
        let right = min(homeX + range, area.maxX - frame.width)
        let goRight = frame.minX - distance < left || (frame.minX + distance <= right && Bool.random())
        action = goRight ? .runRight : .runLeft
        strideX = (goRight ? distance : -distance) / CGFloat(action.durations.count)
    }
}
