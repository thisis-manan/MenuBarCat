import AppKit

/// `--self-check`: fast, seeded simulation of the behaviour plus sprite sanity checks.
func runSelfCheck() -> Never {
    var failures: Set<String> = []
    func check(_ ok: Bool, _ message: @autoclosure () -> String) { if !ok { failures.insert(message()) } }

    for (name, grid) in Sprites.allGrids {
        check(Set(grid.map(\.count)).count == 1, "\(name): rows differ in width")
        for breed in Breed.allCases {
            check(grid.joined().allSatisfy { $0 == "." || breed.color($0) != nil }, "\(name): \(breed) lacks a colour")
        }
    }

    // The bed is clickable exactly where it is drawn, at every size.
    for scale in [1, 1.25, 1.5] {
        let frame = CGRect(x: 100, y: 2, width: 32 * scale, height: 10 * scale), bed = Canvas(grid: Sprites.bed)
        func hit(_ x: Double, _ y: Double) -> Bool { bed.isDrawn(at: CGPoint(x: x, y: y), in: frame) }
        let low = frame.minY + 3 * scale
        check(hit(frame.midX, frame.midY) && hit(frame.minX + 0.2, low) && hit(frame.maxX - 0.2, low), "bed not clickable")
        check(!hit(frame.minX - 0.2, low) && !hit(frame.maxX + 0.2, low), "clickable beside the bed")
        check(!hit(frame.midX, frame.maxY + 0.2) && !hit(frame.midX, frame.minY - 0.2), "clickable above or below the bed")
        check(!hit(frame.minX + 0.2, frame.maxY - 0.2), "clickable at the bed's cut-off corner")
    }

    // Eight independent four-hour lives, run in parallel.
    let tracks = [Track(width: 1470, notch: 642...828, scale: 1.5), Track(width: 1920, notch: nil)]
    var time: [CatBrain.State: Double] = [:]
    var crossings = 0
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: 8) { job in
        let result = simulate(track: tracks[job % 2], seed: UInt64(job / 2 + 1))
        lock.withLock {
            failures.formUnion(result.failures)
            time.merge(result.time, uniquingKeysWith: +)
            crossings += result.crossings
        }
    }
    for s in CatBrain.State.allCases { check(time[s] != nil, "never reached \(s)") }
    check(crossings > 0, "never crossed the notch")

    let total = time.values.reduce(0, +)
    print("Simulated \(Int(total / 3600)) hours, \(crossings) notch crossings")
    for (s, t) in time.sorted(by: { $0.value > $1.value }) {
        print("  " + s.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0) + String(format: "%5.1f%%", t / total * 100))
    }
    failures.sorted().forEach { print("FAIL: \($0)") }
    print(failures.isEmpty ? "All checks passed" : "\(failures.count) checks failed")
    exit(failures.isEmpty ? 0 : 1)
}

private func simulate(track: Track, seed: UInt64) -> (failures: Set<String>, time: [CatBrain.State: Double], crossings: Int) {
    var failures: Set<String> = []
    func check(_ ok: Bool, _ message: @autoclosure () -> String) { if !ok { failures.insert(message()) } }

    var time: [CatBrain.State: Double] = [:]
    var crossings = 0
    var brain = CatBrain(track: track, seed: seed * 100 + (track.notch == nil ? 1 : 0))
    var user = SeededRandom(state: seed)
    var cursor: Double?
    let middle = track.width / 2
    let bed = track.width * 0.8
    var bedTime = 0.0
    brain.setBed(bed)
    var last = brain.state, since = 0.0, side = brain.x < middle
    let dt = 1.0 / 30
    for tick in 0..<(4 * 3600 * 30) {
        if tick % 900 == 0 { cursor = Bool.random(using: &user) ? .random(in: 0...track.width, using: &user) : nil }
        if let c = cursor, tick % 10 == 0 { cursor = min(track.width, max(0, c + .random(in: -12...12, using: &user))) }
        if tick % 20_000 == 19_999 { brain.pet() }
        let beforeX = brain.x
        brain.update(dt: dt, cursor: cursor)
        let state = brain.state
        time[state, default: 0] += dt
        since = state == last ? since + dt : 0
        last = state
        if brain.inBed {
            bedTime += dt
            check(state == .nap && brain.x == bed, "in bed while \(state) or away from it")
        }
        let canRest = track.canRest(brain.x)
        check(since < 200, "stuck in \(state)")
        check(brain.x >= track.halfCat && brain.x <= track.width - track.halfCat, "out of bounds")
        check(abs(brain.x - beforeX) < 6, "teleported in \(state)")
        check(canRest || state == .walk || state == .run || state == .stalk, "\(state) behind the notch")
        if track.notch != nil, canRest, (brain.x < middle) != side { side.toggle(); crossings += 1 }
    }
    check(bedTime > 0, "never used the bed")

    // Commands: go to bed from anywhere, wake up again, and never chase when told not to.
    brain.goToBed()
    for _ in 0..<(60 * 30) { brain.update(dt: dt, cursor: nil) }
    check(brain.inBed, "did not go to bed when asked")
    brain.wake()
    check(brain.state == .stretch && !brain.inBed, "did not wake up when asked")
    brain.chasesCursor = false
    for tick in 0..<(1800 * 30) {
        brain.update(dt: dt, cursor: middle + 300 + Double(tick / 10 % 40))
        check(![.stalk, .crouch, .pounce].contains(brain.state), "chased while chasing is off")
    }
    return (failures, time, crossings)
}

/// `--render-sprites <dir>`: writes an enlarged contact sheet on light and dark backgrounds.
func renderSprites(to dir: String) -> Never {
    var poses: [Pose] = [
        Pose(), Pose(kind: .sit), Pose(kind: .sit, tail: 2, gaze: 1), Pose(kind: .sit, eyes: .closed, earTwitch: true),
        Pose(kind: .sit, eyes: .happy), Pose(kind: .groom, eyes: .closed), Pose(kind: .groom, eyes: .closed, alt: true),
        Pose(kind: .stretch, eyes: .closed, alt: true), Pose(kind: .nap, eyes: .closed), Pose(kind: .nap, eyes: .closed, alt: true),
        Pose(kind: .crouch), Pose(kind: .leap),
    ]
    for stride in [2, 3, 5] { for s in stride == 3 ? [0, 8] : [0, 4, 8, 12, 14] { poses.append(Pose(step: s, stride: stride)) } }
    var cells = poses.map { ($0, Breed.orange) }
    for breed in Breed.allCases {
        cells += [Pose(), Pose(step: 4, stride: 3), Pose(kind: .sit), Pose(kind: .groom, eyes: .closed),
                  Pose(kind: .nap, eyes: .closed), Pose(kind: .stretch, eyes: .closed)].map { ($0, breed) }
    }
    let cols = 6, scale = 7, cw = (Sprites.width + 2) * scale, ch = (Sprites.height + 2) * scale
    let rows = (cells.count + cols - 1) / cols
    let ctx = CGContext(data: nil, width: cols * cw, height: rows * ch * 2, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .none
    for (half, grey) in [0.93, 0.15].enumerated() {
        ctx.setFillColor(gray: grey, alpha: 1)
        ctx.fill(CGRect(x: 0, y: (1 - half) * rows * ch, width: cols * cw, height: rows * ch))
        for (i, cell) in cells.enumerated() {
            let y = (1 - half) * rows * ch + (rows - 1 - i / cols) * ch
            ctx.draw(Sprites.image(cell.0, cell.1), in: CGRect(x: i % cols * cw + scale, y: y + scale,
                                                  width: Sprites.width * scale, height: Sprites.height * scale))
        }
    }
    let url = URL(fileURLWithPath: dir).appendingPathComponent("sprites.png")
    do {
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: url)
        print(url.path)
        exit(0)
    } catch {
        print("Could not write sprites: \(error.localizedDescription)")
        exit(1)
    }
}

/// `--render-art <dir>`: writes AppIcon.iconset and the README's pictures.
func renderArt(to dir: String) -> Never {
    func png(_ w: Int, _ h: Int, _ name: String, _ draw: (CGContext) -> Void) throws {
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(ctx)
        let url = URL(fileURLWithPath: dir).appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: url)
    }
    do {
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let n = points * scale, s = Double(n) / 1024
                try png(n, n, "AppIcon.iconset/icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png") { ctx in
                    ctx.addPath(CGPath(roundedRect: CGRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s),
                                       cornerWidth: 185 * s, cornerHeight: 185 * s, transform: nil))
                    ctx.setFillColor(red: 0.31, green: 0.66, blue: 0.68, alpha: 1)
                    ctx.fillPath()
                    ctx.interpolationQuality = n >= 256 ? .none : .high
                    // The sitting cat occupies columns 2-20 of the canvas, so shift it to the middle.
                    let p = 34 * s
                    ctx.draw(Sprites.image(Pose(kind: .sit), .orange, detail: 8),
                             in: CGRect(x: 512 * s - 11.5 * p, y: 512 * s - 10 * p, width: 30 * p, height: 20 * p))
                }
            }
        }
        let k = 5, cell = 32 * k
        try png(cell * Breed.allCases.count, 24 * k, "cats.png") { ctx in
            ctx.setFillColor(gray: 0.5, alpha: 1)
            ctx.fill(CGRect(x: 0, y: 0, width: cell * Breed.allCases.count, height: 24 * k))
            ctx.interpolationQuality = .none
            for (i, breed) in Breed.allCases.enumerated() {
                let pose = i % 2 == 0 ? Pose(kind: .sit) : Pose(step: 4, stride: 3)
                ctx.draw(Sprites.image(pose, breed), in: CGRect(x: i * cell + k, y: 2 * k, width: 30 * k, height: 20 * k))
            }
        }
        try renderChase(to: URL(fileURLWithPath: dir).appendingPathComponent("chase.gif"))
        try renderDemo(to: URL(fileURLWithPath: dir).appendingPathComponent("demo.gif"))
        exit(0)
    } catch {
        print("Could not write art: \(error.localizedDescription)")
        exit(1)
    }
}

/// One frame of an empty menu bar, drawn the way `CatController` lays things out.
private struct DemoBar {
    static let width = 420.0, height = 33.0, px = 2.0, scale = 1.5, fps = 20.0
    static let pointer = ["K......", "KK.....", "KXK....", "KXXK...", "KXXXK..", "KXXXXK.",
                          "KXXXXXK", "KXXXKKK", "KXKXXK.", "KK.KXK.", "....KK."]
    let ctx: CGContext
    let k = DemoBar.scale * DemoBar.px, ground = DemoBar.px

    init() {
        ctx = CGContext(data: nil, width: Int(Self.width * Self.px), height: Int(Self.height * Self.px), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .none
        ctx.setFillColor(red: 0.16, green: 0.17, blue: 0.21, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
    }

    func draw(_ grid: [String], _ x: Double, _ y: Double, _ k: Double) {
        ctx.draw(Sprites.image(grid: grid), in: CGRect(x: x.rounded(), y: y.rounded(), width: Double(grid[0].count) * k, height: Double(grid.count) * k))
    }

    func draw(_ brain: CatBrain, _ breed: Breed) {
        ctx.saveGState()
        ctx.translateBy(x: (brain.x * Self.px).rounded(), y: ground + (brain.inBed ? 3 * k : (brain.altitude * 3 * Self.px).rounded()))
        ctx.scaleBy(x: brain.facing, y: 1)
        ctx.draw(Sprites.image(brain.pose, breed), in: CGRect(x: -15 * k, y: 0, width: 30 * k, height: 20 * k))
        ctx.restoreGState()
    }

    static func write(_ frames: [CGImage], to url: URL) throws {
        guard let out = CGImageDestinationCreateWithURL(url as CFURL, "com.compuserve.gif" as CFString, frames.count, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationSetProperties(out, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for f in frames {
            CGImageDestinationAddImage(out, f, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]] as CFDictionary)
        }
        guard CGImageDestinationFinalize(out) else { throw CocoaError(.fileWriteUnknown) }
        print("\(url.lastPathComponent): \(frames.count) frames")
    }
}

/// A real stretch of cat life, ending in bed.
private func renderDemo(to url: URL) throws {
    let bedX = 350.0, fps = DemoBar.fps, px = DemoBar.px, act = 9.0
    let track = Track(width: DemoBar.width, notch: nil, scale: DemoBar.scale)

    // Look for a life that starts on the left and shows some variety before bedtime.
    func newBrain(_ seed: UInt64) -> CatBrain { var b = CatBrain(track: track, seed: seed); b.setBed(bedX); return b }
    let seed = (1...5000 as ClosedRange<UInt64>).first { seed in
        var b = newBrain(seed), seen: Set<CatBrain.State> = []
        guard b.x < 110 else { return false }
        for _ in 0..<Int(act * fps) { b.update(dt: 1 / fps, cursor: nil); seen.insert(b.state) }
        return seen.contains(.walk) && (seen.contains(.groom) || seen.contains(.stretch)) && b.x < 230 && !b.headingToBed
    } ?? 1

    var brain = newBrain(seed), frames: [CGImage] = [], asleep = 0.0, time = 0.0
    while asleep < 4, time < 30 {
        if abs(time - act) < 0.5 / fps { brain.goToBed() }
        brain.update(dt: 1 / fps, cursor: nil)
        time += 1 / fps
        if brain.inBed { asleep += 1 / fps }

        let bar = DemoBar(), bedLeft = bedX * px - 16 * bar.k
        bar.draw(Sprites.bed, bedLeft, bar.ground, bar.k)
        bar.draw(brain, .orange)
        if brain.inBed {
            bar.draw(Sprites.bedFront, bedLeft, bar.ground, bar.k)
            let t = asleep.truncatingRemainder(dividingBy: 2) / 2
            if t < 0.85 { bar.draw(Sprites.zed, bedX * px + 20 * bar.k + 10 * t, 30 + 26 * t, px) }
        }
        frames.append(bar.ctx.makeImage()!)
    }
    try DemoBar.write(frames, to: url)
}

/// The cat stalks and pounces at a wiggling pointer, then gets petted.
private func renderChase(to url: URL) throws {
    let fps = DemoBar.fps, px = DemoBar.px
    let track = Track(width: DemoBar.width, notch: nil, scale: DemoBar.scale)

    /// Plays one life; returns its moments from just before the chase, or nil if there wasn't a good one.
    func play(_ seed: UInt64) -> [(brain: CatBrain, pointer: Double, petted: Double)]? {
        var b = CatBrain(track: track, seed: seed), moments: [(brain: CatBrain, pointer: Double, petted: Double)] = []
        guard b.x < 90 else { return nil }
        var pointer = 235.0, started: Int?, stalked = false, landed = -1.0, petted = -1.0, pounced = false
        for i in 0..<Int(25 * fps) {
            let t = Double(i) / fps
            if landed < 0 { pointer = 235 + 22 * sin(t * 3.1) + 7 * sin(t * 7.3) } else { pointer += (b.x - pointer) * 0.14 }
            b.update(dt: 1 / fps, cursor: pointer)
            if b.state == .stalk { stalked = true }
            if started == nil, b.state == .stalk { started = i }
            if b.state == .pounce { pounced = true }
            if pounced, landed < 0, b.state != .pounce { landed = t }
            if landed >= 0, petted < 0, t - landed > 1.2 { guard b.pet() else { return nil }; petted = 0 }
            if petted >= 0 { petted += 1 / fps }
            moments.append((b, pointer, petted))
            if petted > 2.2 {
                guard stalked, let s = started, s > Int(2 * fps) else { return nil }
                return Array(moments[(s - Int(1.5 * fps))...])
            }
        }
        return nil
    }
    guard let moments = (1...5000 as ClosedRange<UInt64>).lazy.compactMap(play).first else { throw CocoaError(.fileWriteUnknown) }
    let frames = moments.map { m in
        let bar = DemoBar()
        bar.draw(m.brain, .grey)
        for (i, side) in [14.0, -14, 20].enumerated() {
            let t = (m.petted - Double(i) * 0.3) / 1.2
            if m.petted >= 0, t > 0, t < 0.95 { bar.draw(Sprites.heart, (m.brain.x + side * DemoBar.scale) * px - 7, 26 + 24 * t, px) }
        }
        bar.draw(DemoBar.pointer, m.pointer * px, 12, px)
        return bar.ctx.makeImage()!
    }
    try DemoBar.write(frames, to: url)
}
