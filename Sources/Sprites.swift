import AppKit

struct Companion {
    let name: String
    let sheet: String
    let portrait: CGRect
    var catActions: String?
    var rows: [Action] = [.idle, .runRight, .runLeft, .wave, .jump, .sigh, .shrug, .busy, .look]

    static let all = [
        Companion(name: String(localized: "character.jude"), sheet: "Jude",
                  portrait: CGRect(x: 49, y: 0, width: 92, height: 92)),
        Companion(name: String(localized: "character.murdonna"), sheet: "Murdonna",
                  portrait: CGRect(x: 40, y: 0, width: 106, height: 106),
                  catActions: "CatActions"),
        Companion(name: String(localized: "character.britney"), sheet: "Britney",
                  portrait: CGRect(x: 54, y: 4, width: 84, height: 84),
                  rows: [.idle, .runRight, .runLeft, .wave, .jump, .shrug, .busy])
    ]
}

struct SizePreset {
    let name: String
    let iconScale: CGFloat

    static let all = [
        SizePreset(name: String(localized: "size.standard"), iconScale: 1)
    ]

    var windowSize: CGSize {
        // Finder specifies the icon's side in points, independent of display density.
        let finder = UserDefaults.standard.persistentDomain(forName: "com.apple.finder")
        let desktop = finder?["DesktopViewSettings"] as? [String: Any]
        let icons = desktop?["IconViewSettings"] as? [String: Any]
        let preferredSize = (icons?["iconSize"] as? NSNumber)?.doubleValue ?? 0
        let side = preferredSize > 0 ? preferredSize : 64
        let height = (side * iconScale).rounded()
        return CGSize(width: (height * SpriteSheet.cell.width / SpriteSheet.cell.height).rounded(),
                      height: height)
    }
}

enum Action {
    case idle, runRight, runLeft, wave, jump, sigh, shrug, busy, look
    case groom, stretch, roll, glance

    var durations: [TimeInterval] {
        switch self {
        case .idle: return [0.85, 0.4, 0.08, 0.07, 0.4, 0.6]
        case .runRight, .runLeft: return Array(repeating: 0.08, count: 8)
        case .wave: return [0.18, 0.22, 0.22, 0.18]
        case .jump: return [0.12, 0.11, 0.19, 0.11, 0.14]
        case .sigh: return Array(repeating: 0.23, count: 8)
        case .shrug, .busy, .look: return Array(repeating: 0.24, count: 6)
        case .groom: return [0.24, 0.26, 0.32, 0.28, 0.32, 0.28, 0.32, 0.24]
        case .stretch: return [0.12, 0.18, 0.2, 0.35, 0.55, 0.24, 0.18, 0.12]
        case .roll: return [0.1, 0.16, 0.16, 0.15, 0.35, 0.2, 0.16, 0.1]
        case .glance: return Array(repeating: 0.085, count: 16)
        }
    }
}

struct SpriteSheet {
    static let cell = CGSize(width: 192, height: 208)
    let portrait: NSImage
    private let sequences: [Action: [[CGImage]]]
    let gestures: [Action]
    var groomingCount: Int { sequences[.groom]?.count ?? 0 }
    var isCat: Bool { groomingCount > 0 }

    init(_ companion: Companion) {
        let atlas = Self.load(companion.sheet, rows: companion.catActions == nil ? companion.rows.count : 11)
        let head = atlas.cropping(to: companion.portrait)!
        portrait = NSImage(cgImage: head, size: NSSize(width: 18, height: 18))
        var clips: [Action: [[CGImage]]] = [:]
        for (row, action) in companion.rows.enumerated() {
            clips[action] = [Self.slice(atlas, row: row, action: action)]
        }
        if let name = companion.catActions {
            let poses = Self.load(name, rows: 5)
            clips[.groom] = (0..<3).map { Self.slice(poses, row: $0, action: .groom) }
            clips[.stretch] = [Self.slice(poses, row: 3, action: .stretch)]
            clips[.roll] = [Self.slice(poses, row: 4, action: .roll)]
            let gaze = Self.slice(atlas, row: 9, action: .glance)
            clips[.glance] = [gaze, Array(gaze.reversed())]
        }
        sequences = clips
        gestures = companion.rows.filter { ![.idle, .runRight, .runLeft].contains($0) }
    }

    private static func load(_ name: String, rows: Int) -> CGImage {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == Int(cell.width) * 8, image.height >= Int(cell.height) * rows else {
            fatalError("Missing or invalid sprite sheet for \(name)")
        }
        return image
    }

    private static func slice(_ image: CGImage, row: Int, action: Action) -> [CGImage] {
        action.durations.indices.map { index in
            let origin = CGPoint(x: CGFloat(index % 8) * cell.width, y: CGFloat(row + index / 8) * cell.height)
            return image.cropping(to: CGRect(origin: origin, size: cell))!
        }
    }

    func image(for action: Action, frame index: Int, variant: Int = 0) -> CGImage {
        let clips = sequences[action]!
        return clips[variant % clips.count][index]
    }
}

final class SpriteView: NSView {
    var image: CGImage? {
        didSet { needsDisplay = true }
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let image, let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)
        // Resample the original frame for this display, preserving hard edges on enlargement.
        let deviceHeight = abs(context.convertToDeviceSpace(bounds).height)
        context.interpolationQuality = deviceHeight < CGFloat(image.height) ? .high : .none
        context.draw(image, in: bounds)
    }
}
