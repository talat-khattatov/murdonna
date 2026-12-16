import Foundation

// Interpolate three positions per running frame so a long dash still moves smoothly.
struct Travel {
    static let tickDuration: TimeInterval = 0.08 / 3
    let start: CGPoint
    let end: CGPoint
    let totalTicks: Int
    private let lift: CGFloat
    var tick: Int

    init(from frame: CGRect, home: CGPoint, area: CGRect, isCat: Bool) {
        start = frame.origin
        let unit = frame.height
        let range = unit * (isCat ? 5 : 2.5)
        let left = max(home.x - range, area.minX)
        let right = min(home.x + range, area.maxX - frame.width)
        let distance = unit * (isCat ? CGFloat.random(in: 2...4.5) : CGFloat.random(in: 0.8...1.6))
        let goRight = start.x - left < distance || (right - start.x >= distance && Bool.random())
        let x = goRight ? min(start.x + distance, right) : max(start.x - distance, left)
        let y = isCat ? home.y + unit * CGFloat.random(in: -1.6...1.6) : start.y
        end = CGPoint(x: x, y: min(max(y, area.minY), area.maxY - frame.height))
        let cycles = max(1, Int((hypot(end.x - start.x, end.y - start.y) / (unit * 1.5)).rounded()))
        totalTicks = cycles * 8 * 3
        let clearance = area.maxY - frame.height - max(start.y, end.y)
        lift = isCat ? min(max(0, clearance), unit * CGFloat.random(in: 0.3...1)) : 0
        tick = isCat ? -12 : 0
    }

    var action: Action {
        if tick < 0 { return .glance }
        return end.x > start.x ? .runRight : .runLeft
    }

    var frameIndex: Int {
        if tick < 0 {
            let direction = end.x > start.x ? 4 : 12
            return direction + (end.y < start.y ? 1 : -1) * (end.x > start.x ? 1 : -1)
        }
        return (tick / 3) % 8
    }

    var position: CGPoint {
        let t = CGFloat(max(0, tick)) / CGFloat(totalTicks)
        return CGPoint(x: start.x + (end.x - start.x) * t,
                       y: start.y + (end.y - start.y) * t + lift * 4 * t * (1 - t))
    }
}
