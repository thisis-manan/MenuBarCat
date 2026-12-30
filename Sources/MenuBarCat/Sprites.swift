import CoreGraphics
import Foundation

/// Everything that determines one drawn frame. Hashable so finished images can be cached.
struct Pose: Hashable {
    enum Kind { case stand, sit, groom, stretch, nap, crouch, leap, eat }
    enum Eyes { case open, closed, happy }
    var kind = Kind.stand
    var step = 0        // leg cycle position, 0..<Sprites.steps
    var stride = 0      // how far each foot swings, in pixels; 0 means standing still
    var tail = 0        // -2...2
    var eyes = Eyes.open
    var gaze = 0        // -1...1, relative to the way the cat faces
    var earTwitch = false
    var alt = false     // second frame for breathing, licking, chewing and wiggling
    var accessory = Accessory.none
}

/// The cat is composed from small text grids plus code-drawn legs and tail. It faces right.
enum Sprites {
    static let width = 30, height = 20, steps = 16

    // Grid letters are roles, coloured by `Breed`:
    // K outline, O coat, S stripe, D shaded coat, W belly, E eye, P pink, A ear, N mask, M muzzle,
    // L leg, Q paw, T tail, U tail tip, C and B calico patches; H, X and Z are for
    // hearts and Zs; R, V and Y for the bed; F, G and J for accessories; I for the treat.

    static let head = [
        ".K.......K.",
        "KAK.....KAK",
        "KPAKKKKKAPK",
        "KCCCSOSOOOK",
        "KCCCOOOOOOK",
        "KCCONNNOOOK",
        "KCOONNNOOOK",
        "KOMMMPMMMOK",
        ".KMMMMMMMK.",
        "..KKKKKKK..",
    ]
    static let body = [
        ".KKKKKKKKKKKK.",
        "KCSCCSOOSBBOOK",
        "KCSCCSOOSBBBOK",
        "KCCCOOOOBBBOOK",
        "KOOOOOOOOOOWWK",
        "KOOWWWWWWWWWOK",
        ".KKKKKKKKKKKK.",
    ]
    static let sitting = [
        "....KKKKKKK...",
        "...KOOOOBBOK..",
        "..KSOOOOBBWK..",
        ".KSOCCOOOWWK..",
        ".KOCCCCOOWWK..",
        "KSOCCCCOOWWK..",
        "KOOCKKOOOWWK..",
        "KOOKOOKOOWWKK.",
        "KOOKOOOKWWWWQK",
        ".KKKKKKKKKKKK.",
    ]
    static let curled = [
        ".....KKKKKKK.....",
        "...KKOSBBSBBKK...",
        "..KOCSOOSBBSOOK..",
        ".KCCCCOOOBBOOOOK.",
        "KOCCCCOOOOOOOOOOK",
        "KOOCCOOOOOOOOOOOK",
        "KOOOOOOOOOOOOOOOK",
        ".KKKKKKKKKKKKKKK.",
    ]
    static let heart = [
        ".HH.HH.",
        "HXHHHHH",
        "HHHHHHH",
        ".HHHHH.",
        "..HHH..",
        "...H...",
    ]
    static let bed = [
        "....KKKKKKKKKKKKKKKKKKKKKKKK....",
        "..KKRRRRRRRRRRRRRRRRRRRRRRRRKK..",
        ".KRRVVVVVVVVVVVVVVVVVVVVVVVVRRK.",
        "KRRVYYYYYYYYYYYYYYYYYYYYYYYYVRRK",
        "KRRYYYYYYYYYYYYYYYYYYYYYYYYYYRRK",
        "KRRRKKKKKKKKKKKKKKKKKKKKKKKKRRRK",
        "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
        "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
        "KVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVK",
        ".KKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.",
    ]
    /// The near rim, drawn again over a cat that is lying in the bed.
    static let bedFront = Array(bed.suffix(5))
    static let zed = ["ZZZZ", "..Z.", ".Z..", "ZZZZ"]

    static let treat = [
        "..KKKK.KK",
        ".KIIIIKIK",
        "KIEIIIIIK",
        ".KIIIIKIK",
        "..KKKK.KK",
    ]
    static let yarn = [
        "..KKKK..",
        ".KJZJJK.",
        "KJZJJZJK",
        "KZJJZJJK",
        "KJJZJJZK",
        "KJZJJZJK",
        ".KZJJJK.",
        "..KKKK..",
    ]

    static var allGrids: [String: [String]] {
        var all = ["head": head, "body": body, "sitting": sitting, "curled": curled, "heart": heart, "zed": zed, "bed": bed,
                   "treat": treat, "yarn": yarn]
        for a in Accessory.allCases where a != .none {
            all[a.rawValue] = a.grid
            if !a.sideGrid.isEmpty { all[a.rawValue + " (side)"] = a.sideGrid }
        }
        return all
    }

    private struct Key: Hashable { let pose: Pose, breed: Breed, detail: Int }
    private static var cache: [Key: CGImage] = [:]

    /// `detail` is image pixels per sprite pixel.
    static func image(_ pose: Pose, _ breed: Breed, detail: Int = 1) -> CGImage {
        let key = Key(pose: pose, breed: breed, detail: detail)
        if let hit = cache[key] { return hit }
        let made = render(pose).cgImage(detail: detail, color: breed.color)
        cache[key] = made
        return made
    }

    static func image(grid: [String], detail: Int = 1, bed: BedColor = .teal) -> CGImage {
        Canvas(grid: grid).cgImage(detail: detail) { bed.color($0) ?? Breed.orange.color($0) }
    }

    // MARK: Composition

    static func render(_ p: Pose) -> Canvas {
        var c = Canvas(width: width, height: height)
        switch p.kind {
        case .stand:
            // The body dips slightly twice per stride.
            let bob = p.stride > 0 && (p.step % (steps / 2)) < steps / 4 ? 1 : 0
            drawTail(&c, [(6, 11), (5, 10), (4, 9), (3, 8), (3, 7), (3, 6), (3, 5), (4, 4)], sway: p.tail)
            drawLegs(&c, p, top: 13, bodyX: 5)
            c.stamp(body, 5, 8 + bob)
            drawHead(&c, p, 16, 2 + bob)
        case .crouch:
            let wiggle = p.alt ? 1 : 0
            drawTail(&c, [(6, 14), (5, 14), (4, 14), (3, 13), (2, 12), (2, 11)], sway: p.tail)
            drawLegs(&c, p, top: 16, bodyX: 5)
            c.stamp(body, 5 - wiggle, 11)
            drawHead(&c, p, 16, 8)
        case .eat:
            drawTail(&c, [(6, 11), (5, 10), (4, 9), (3, 8), (3, 7), (3, 6), (3, 5), (4, 4)], sway: p.tail)
            drawLegs(&c, p, top: 13, bodyX: 5)
            c.stamp(body, 5, 8)
            drawHead(&c, p, 16, p.alt ? 9 : 8)
        case .leap:
            drawTail(&c, [(6, 10), (5, 10), (4, 9), (3, 9), (2, 8), (1, 8)], sway: 0)
            c.leg(x: 7, top: 12, bottom: 16, dx: -4, fill: "L")
            c.leg(x: 9, top: 12, bottom: 16, dx: -4, fill: "D")
            c.leg(x: 16, top: 12, bottom: 16, dx: 6, fill: "D")
            c.leg(x: 18, top: 12, bottom: 15, dx: 7, fill: "L")
            c.stamp(body, 5, 7)
            drawHead(&c, p, 16, 1)
        case .sit, .groom:
            let lift = max(0, p.tail)
            drawTail(&c, [(8, 17), (7, 17), (6, 17), (5, 17), (4, 17 - lift / 2), (3, 17 - lift), (2, 16 - lift)], sway: 0)
            c.stamp(sitting, 6, 10)
            if p.kind == .groom {
                drawHead(&c, p, 9, 2)
                // Raised paw rubbing the cheek, with a hint of tongue.
                let y = p.alt ? 8 : 10
                c.outlined([(17, y), (18, y), (17, y + 1), (18, y + 1)], fill: "Q")
                c.outlined((y + 2...13).flatMap { [(17, $0), (16, $0)] }, fill: "L")
                c.set(15, 10, "P")
            } else {
                drawHead(&c, p, 9, p.alt ? 2 : 1)
            }
        case .stretch:
            // Bottom up, chest down, front paws reaching forward.
            drawTail(&c, [(6, 9), (5, 8), (4, 7), (4, 6), (4, 5), (4, 4), (5, 3)], sway: p.tail)
            c.leg(x: 9, top: 12, bottom: 18, dx: 0, fill: "D")
            c.leg(x: 7, top: 12, bottom: 18, dx: 0, fill: "L")
            c.stampSheared(body, 5, 7, drop: 5)
            let reach = p.alt ? 28 : 27
            c.outlined((17...reach).flatMap { [($0, 17), ($0, 18)] }, fill: "Q")
            drawHead(&c, p, 15, 8)
        case .nap:
            if p.alt { c.stamp(curled, 4, 11) }   // breathing in
            c.stamp(p.alt ? Array(curled.dropFirst(3)) : curled, 4, p.alt ? 15 : 12)
            drawHead(&c, p, 15, 10)
            drawTail(&c, [(5, 16), (6, 17), (7, 17), (8, 17), (9, 17), (10, 17), (11, 17), (12, 17)], sway: 0)
        }
        return c
    }

    private static func drawHead(_ c: inout Canvas, _ p: Pose, _ x: Int, _ y: Int) {
        // Bow ties and bandanas go behind the head, against the neck.
        if p.accessory != .collar, let row = p.accessory.grid.first {
            switch p.kind {
            case .nap, .crouch, .stretch, .eat: c.stamp(p.accessory.sideGrid, x - 3, y + 4)
            case .sit, .groom: c.stamp(p.accessory.grid, x + 5 - row.count / 2, y + 9)
            case .stand, .leap: c.stamp(p.accessory.grid, x + 2 - row.count / 2, y + 9)
            }
        }
        c.stamp(head, x, y)
        if p.earTwitch {
            c.set(x + 1, y, ".")
            c.set(x, y + 1, "."); c.set(x + 1, y + 1, "K")
        }
        for (side, ex) in [(-1, x + 3), (1, x + 7)] {
            switch p.eyes {
            case .open:
                c.set(ex + p.gaze, y + 5, "E"); c.set(ex + p.gaze, y + 6, "E")
            case .closed:
                c.set(ex, y + 6, "E"); c.set(ex + side, y + 6, "E")
            case .happy:
                c.set(ex, y + 5, "E"); c.set(ex - 1, y + 6, "E"); c.set(ex + 1, y + 6, "E")
            }
        }
        if p.accessory == .collar { c.stamp(p.accessory.grid, x + 2, y + 9) }
    }

    private static func drawTail(_ c: inout Canvas, _ path: [(Int, Int)], sway: Int) {
        var pixels: [(Int, Int)] = []
        for (i, pt) in path.enumerated() {
            let shift = Int((Double(sway * i) / Double(path.count - 1)).rounded())
            pixels += [(pt.0 + shift, pt.1), (pt.0 + shift + 1, pt.1)]
        }
        c.outlined(pixels, fill: "T")
        for q in pixels.suffix(2) { c.set(q.0, q.1, "U") }
    }

    private static func drawLegs(_ c: inout Canvas, _ p: Pose, top: Int, bodyX: Int) {
        // (hip, colour, phase offset): far legs first so the near ones overlap them.
        let running = p.stride >= 4
        let legs: [(Int, Character, Double)] = [
            (4, "D", running ? 0.1 : 0.5), (8, "D", running ? 0.6 : 0.25),
            (2, "L", 0), (10, "L", running ? 0.5 : 0.75),
        ]
        for (hip, fill, offset) in legs {
            var dx = 0.0, lift = 0
            if p.stride > 0 {
                let t = (Double(p.step) / Double(steps) + offset).truncatingRemainder(dividingBy: 1)
                let a = Double(p.stride)
                if t < 0.5 { dx = a - 4 * a * t } else { dx = -a + 4 * a * (t - 0.5); lift = running ? 2 : 1 }
            }
            c.leg(x: bodyX + hip, top: top, bottom: 18 - lift, dx: Int(dx.rounded()), fill: fill)
        }
    }
}

/// A tiny pixel buffer addressed by role letters, origin at the top left.
struct Canvas {
    let width: Int, height: Int
    private(set) var px: [Character]

    init(width: Int, height: Int) {
        self.width = width; self.height = height
        px = Array(repeating: ".", count: width * height)
    }

    mutating func set(_ x: Int, _ y: Int, _ ch: Character) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        px[y * width + x] = ch
    }

    init(grid: [String]) {
        self.init(width: grid[0].count, height: grid.count)
        stamp(grid, 0, 0)
    }

    /// Whether a drawn pixel is under `p` when this is shown in `frame` (y pointing up), mirrored if `flipped`.
    func isDrawn(at p: CGPoint, in frame: CGRect, flipped: Bool = false) -> Bool {
        let fromLeft = flipped ? frame.maxX - p.x : p.x - frame.minX
        let x = Int((fromLeft / frame.width * Double(width)).rounded(.down))
        let y = Int(((frame.maxY - p.y) / frame.height * Double(height)).rounded(.down))
        return x >= 0 && y >= 0 && x < width && y < height && px[y * width + x] != "."
    }

    mutating func stamp(_ grid: [String], _ x: Int, _ y: Int) { stampSheared(grid, x, y, drop: 0) }

    /// `drop` lowers the right-hand edge by that many pixels.
    mutating func stampSheared(_ grid: [String], _ x: Int, _ y: Int, drop: Int) {
        for (r, row) in grid.enumerated() {
            for (col, ch) in row.enumerated() where ch != "." {
                set(x + col, y + r + col * drop / max(1, row.count - 1), ch)
            }
        }
    }

    mutating func outlined(_ pixels: [(Int, Int)], fill: Character) {
        for (x, y) in pixels {
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { set(x + dx, y + dy, "K") }
        }
        for (x, y) in pixels { set(x, y, fill) }
    }

    mutating func leg(x: Int, top: Int, bottom: Int, dx: Int, fill: Character) {
        var pixels: [(Int, Int)] = []
        for y in top...bottom {
            let shift = Int((Double(dx * (y - top)) / Double(max(1, bottom - top))).rounded())
            pixels += [(x + shift, y), (x + shift + 1, y)]
        }
        outlined(pixels, fill: fill)
        for q in pixels.suffix(2) { set(q.0, q.1, "Q") }
    }

    func cgImage(detail: Int, color: (Character) -> UInt32?) -> CGImage {
        let width = self.width * detail, height = self.height * detail
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for i in 0..<(width * height) {
            guard let rgb = color(px[i / width / detail * self.width + i % width / detail]) else { continue }
            bytes[i * 4] = UInt8(rgb >> 16 & 255)
            bytes[i * 4 + 1] = UInt8(rgb >> 8 & 255)
            bytes[i * 4 + 2] = UInt8(rgb & 255)
            bytes[i * 4 + 3] = 255
        }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!,
            decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
}
