import AppKit

struct Companion {
    let name: String
    let sheet: String
    let portrait: CGRect

    static let all = [
        Companion(name: String(localized: "character.jude"), sheet: "Jude",
                  portrait: CGRect(x: 49, y: 0, width: 92, height: 92))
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

// Each action uses a row in the Codex Pets atlas. Durations exclude empty cells.
enum Action: Int, CaseIterable {
    case idle, runRight, runLeft, wave, jump, sigh, shrug, think, look

    var durations: [TimeInterval] {
        switch self {
        case .idle: return [0.85, 0.4, 0.08, 0.07, 0.4, 0.6]
        case .runRight, .runLeft: return Array(repeating: 0.08, count: 8)
        case .wave: return [0.18, 0.22, 0.22, 0.18]
        case .jump: return [0.12, 0.11, 0.19, 0.11, 0.14]
        case .sigh: return Array(repeating: 0.23, count: 8)
        case .shrug, .think, .look: return Array(repeating: 0.24, count: 6)
        }
    }
}

struct SpriteSheet {
    static let cell = CGSize(width: 192, height: 208)
    let portrait: NSImage
    private let frames: [[CGImage]]

    init(_ companion: Companion) {
        guard let url = Bundle.main.url(forResource: companion.sheet, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let atlas = CGImageSourceCreateImageAtIndex(source, 0, nil),
              atlas.width == Int(Self.cell.width) * 8,
              atlas.height >= Int(Self.cell.height) * Action.allCases.count,
              let head = atlas.cropping(to: companion.portrait) else {
            fatalError("Missing or invalid sprite sheet for \(companion.name)")
        }
        portrait = NSImage(cgImage: head, size: NSSize(width: 18, height: 18))
        frames = Action.allCases.map { action in
            action.durations.indices.map { index in
                let origin = CGPoint(x: CGFloat(index) * Self.cell.width,
                                     y: CGFloat(action.rawValue) * Self.cell.height)
                return atlas.cropping(to: CGRect(origin: origin, size: Self.cell))!
            }
        }
    }

    subscript(action: Action, index: Int) -> CGImage {
        frames[action.rawValue][index]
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
