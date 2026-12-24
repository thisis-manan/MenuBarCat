import Foundation

/// The strip the cat lives on. `x` positions are the cat's centre, in points from the left.
struct Track: Equatable {
    var width: Double
    var notch: ClosedRange<Double>?
    var scale = 1.0    // points per sprite pixel
    var halfCat: Double { 13 * scale }

    /// Stretches where the cat may stop and be fully visible.
    var restable: [ClosedRange<Double>] { spans(margin: halfCat) }

    /// Where the centre of something `margin` wide on each side fits without touching the notch.
    func spans(margin: Double) -> [ClosedRange<Double>] {
        let lo = margin, hi = max(margin, width - margin)
        guard let n = notch else { return [lo...hi] }
        var out: [ClosedRange<Double>] = []
        if n.lowerBound - margin > lo { out.append(lo...(n.lowerBound - margin)) }
        if n.upperBound + margin < hi { out.append((n.upperBound + margin)...hi) }
        return out.isEmpty ? [lo...hi] : out
    }

    func canRest(_ x: Double) -> Bool { restable.contains { $0.contains(x) } }

    func nearestRest(_ x: Double, margin: Double? = nil) -> Double {
        spans(margin: margin ?? halfCat).map { min(max(x, $0.lowerBound), $0.upperBound) }.min { abs($0 - x) < abs($1 - x) }!
    }
}

struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {   // SplitMix64
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

struct CatBrain {
    enum State: String, CaseIterable { case walk, run, stalk, sit, look, groom, stretch, nap, crouch, pounce, petted }

    private(set) var state = State.sit
    private(set) var x: Double
    private(set) var altitude = 0.0
    private(set) var facing = 1.0
    private(set) var energy = 0.8
    private(set) var track: Track
    private(set) var inBed = false
    private(set) var headingToBed = false
    private(set) var bed: Double?    // centre of the bed, if there is one the cat can reach
    var chasesCursor = true

    private var rng: SeededRandom
    private var clock = 0.0          // total time lived
    private var elapsed = 0.0        // time in this state
    private var duration = 2.0       // planned length of a resting state
    private var velocity = 0.0
    private var cruise = 0.0
    private var target = 0.0
    private var pauseAt: Double?     // spot for a mid-walk pause
    private var stridePhase = 0.0
    private var leapFrom = 0.0
    private var chasing = false
    private var gaze = 0
    private var longSleep = false

    private var cursor: Double?      // cursor x when it is close to the bar
    private var lastCursor: Double?
    private var cursorMoved = -100.0
    private var interestCooldown = 6.0
    private var nextBlink = 2.0, nextEar = 5.0, tailBurst = 3.0

    init(track: Track, seed: UInt64) {
        self.track = track
        rng = SeededRandom(state: seed)
        x = 0
        x = randomSpot()
    }

    var isMoving: Bool { [.walk, .run, .stalk, .pounce, .crouch].contains(state) }

    mutating func setTrack(_ new: Track) {
        guard new != track else { return }
        track = new
        x = track.nearestRest(x)
        enter(.sit, for: 1...3)
    }

    mutating func setBed(_ new: Double?) {
        let usable = new.flatMap { track.canRest($0) ? $0 : nil }
        guard usable != bed else { return }
        bed = usable
        if let b = usable {
            if inBed { x = b } else if headingToBed { target = b }
        } else {
            inBed = false
            headingToBed = false
        }
    }

    /// Asked to sleep: trots to the bed and stays there a good while.
    mutating func goToBed() {
        if inBed { duration = elapsed + random(300...600); return }
        guard let b = bed else {
            if track.canRest(x) { enter(.nap, for: 300...600) }
            return
        }
        chasing = false
        begin(.run, to: b, speed: 60)
        headingToBed = true
        longSleep = true
    }

    mutating func wake() {
        if state == .nap { enter(.stretch, for: 1.6...2.4) } else { headingToBed = false }
        energy = max(energy, 0.7)
    }

    /// Returns false when the cat can't be petted right now (mid-leap, or behind the notch).
    @discardableResult
    mutating func pet() -> Bool {
        guard state != .pounce, track.canRest(x) else { return false }
        energy = min(1, energy + 0.1)
        enter(.petted, for: 2...3)
        return true
    }

    // MARK: Tick

    mutating func update(dt: Double, cursor newCursor: Double?) {
        clock += dt
        elapsed += dt
        interestCooldown -= dt
        if let c = newCursor, lastCursor.map({ abs($0 - c) > 1 }) ?? true { cursorMoved = clock }
        cursor = newCursor
        lastCursor = newCursor

        switch state {
        case .nap: energy = min(1, energy + 0.011 * dt)
        case .run, .pounce: energy = max(0, energy - 0.03 * dt)
        default: energy = max(0, energy - 0.0035 * dt)
        }
        if clock > nextBlink + 0.15 { nextBlink = clock + random(2...6) }
        if clock > nextEar + 0.18 { nextEar = clock + random(4...14) }
        if clock > tailBurst + 1.6 { tailBurst = clock + random(2...9) }

        noticeCursor()

        switch state {
        case .walk, .run, .stalk: travel(dt)
        case .crouch: if elapsed > duration { leapFrom = x; enter(.pounce, for: 0.45...0.45) }
        case .pounce:
            let t = min(1, elapsed / duration)
            let before = x
            x = leapFrom + (target - leapFrom) * t
            velocity = (x - before) / max(dt, 0.001)
            altitude = sin(.pi * t)
            if t >= 1 {
                altitude = 0
                interestCooldown = random(15...45)
                enter(.look, for: 1...3)
            }
        default: if elapsed > duration { chooseNext() }
        }
    }

    private mutating func noticeCursor() {
        gaze = 0
        guard !headingToBed else { return }
        guard let c = cursor, clock - cursorMoved < 3, abs(c - x) < 170 else { return }
        let awakeAndStill = [.sit, .look, .groom].contains(state)
        if awakeAndStill {
            if abs(c - x) > 22 { facing = c > x ? 1 : -1 }
            gaze = abs(c - x) < 10 ? 0 : 1
        }
        if chasing, state == .run || state == .stalk { target = besideCursor(c) }

        guard interestCooldown <= 0, awakeAndStill || state == .walk, track.canRest(x) else { return }
        interestCooldown = random(5...10)
        let playful = chasesCursor && chance(0.25 + 0.4 * energy) && energy > 0.2 && abs(besideCursor(c) - x) > 25
        guard playful else { return enter(.look, for: 1.5...4) }
        target = besideCursor(c)
        chasing = true
        if chance(0.5) { begin(.stalk, to: target, speed: random(9...13)) }
        else { begin(.run, to: target, speed: random(55...80)) }
    }

    /// Next to the pointer rather than on it, so a chase never covers what you're about to click.
    private func besideCursor(_ c: Double) -> Double {
        track.nearestRest(c + (x < c ? -1 : 1) * (track.halfCat + 8))
    }

    // MARK: Movement

    private mutating func begin(_ s: State, to: Double, speed: Double) {
        enter(s, for: 0...0)
        target = to
        cruise = speed
        pauseAt = nil
    }

    private mutating func travel(_ dt: Double) {
        let distance = target - x
        let accel = state == .run ? 140.0 : 30.0

        if chasing, state != .walk, abs(distance) < 34, abs(distance) > 12, track.canRest(x) {
            facing = distance > 0 ? 1 : -1
            return enter(.crouch, for: 0.5...1.1)
        }
        if abs(distance) < 0.6 || (velocity * distance > 0 && abs(velocity) * dt >= abs(distance)) {
            x = target
            return arrive()
        }
        // Speed up gently, and brake in time to stop on the target.
        let wanted = (distance > 0 ? 1.0 : -1.0) * min(cruise, max(4, (2 * accel * abs(distance)).squareRoot()))
        velocity += min(max(wanted - velocity, -accel * 2 * dt), accel * 2 * dt)
        let step = velocity * dt
        x = min(max(x + step, track.halfCat), max(track.halfCat, track.width - track.halfCat))
        if abs(velocity) > 1 { facing = velocity > 0 ? 1 : -1 }
        // A planted foot travels 2 strides per half cycle, so it stays put on the ground.
        stridePhase = (stridePhase + abs(step) / (Double(4 * stride) * track.scale)).truncatingRemainder(dividingBy: 1)

        if let p = pauseAt, abs(x - p) < 2 {
            pauseAt = nil
            if track.canRest(x) { enter(.look, for: 0.8...2.5) }
        }
    }

    private var stride: Int {
        let v = abs(velocity) / track.scale
        return v < 20 ? 2 : v < 42 ? 3 : 5
    }

    private mutating func arrive() {
        if headingToBed {
            enter(.nap, for: longSleep ? 300...600 : 45...120)
            inBed = true
            facing = 1
            return
        }
        if chance(0.5) { enter(.look, for: 1...3) } else { enter(.sit, for: 3...10) }
    }

    // MARK: Decisions

    private mutating func enter(_ s: State, for range: ClosedRange<Double>) {
        let wasMoving = [.walk, .run, .stalk].contains(state)
        state = s
        elapsed = 0
        altitude = 0
        duration = random(range)
        inBed = false
        headingToBed = false
        let moving = [.walk, .run, .stalk].contains(s)
        if !moving || !wasMoving { velocity = 0 }
        if !moving && s != .crouch { chasing = false }
    }

    private mutating func chooseNext() {
        switch state {
        case .nap: return enter(.stretch, for: 1.6...2.4)
        case .stretch where chance(0.6): return wander()
        default: break
        }
        // Weights shift with energy: lively cats roam, tired cats settle.
        let options: [(State, Double)] = [
            (.walk, 4 + 4 * energy),
            (.run, energy > 0.35 ? 1.6 * energy : 0),
            (.sit, state == .sit ? 0.5 : 2.5),
            (.look, state == .look ? 0.3 : 1.5),
            (.groom, state == .groom ? 0 : 1.8),
            (.stretch, state == .stretch ? 0 : 0.5),
            (.nap, energy < 0.75 ? 9 * pow(1 - energy, 2) : 0),
        ]
        var roll = random(0...options.reduce(0) { $0 + $1.1 })
        let pick = options.first { roll -= $0.1; return roll <= 0 && $0.1 > 0 }?.0 ?? .walk
        switch pick {
        case .walk: wander()
        case .run: begin(.run, to: farSpot(), speed: random(50...85))
        case .sit: enter(.sit, for: 4...14)
        case .look: enter(.look, for: 1.5...5)
        case .groom: enter(.groom, for: 4...9)
        case .stretch: enter(.stretch, for: 1.4...2.2)
        default:
            if let b = bed, chance(0.8) {
                begin(.walk, to: b, speed: random(22...32))
                headingToBed = true
                longSleep = false
            } else {
                enter(.nap, for: 35...110)
            }
        }
    }

    private mutating func wander() {
        // Mostly short strolls, now and then a trip across the whole bar.
        let to = chance(0.3) ? randomSpot() : track.nearestRest(x + random(40...260) * (chance(0.5) ? 1 : -1))
        guard abs(to - x) > 15 else { return begin(.walk, to: farSpot(), speed: random(13...20)) }
        begin(.walk, to: to, speed: abs(to - x) > 350 ? random(24...38) : random(12...22))
        if chance(0.35) { pauseAt = x + (to - x) * random(0.3...0.7) }
    }

    private mutating func randomSpot() -> Double {
        let spans = track.restable
        var roll = random(0...spans.reduce(0) { $0 + $1.upperBound - $1.lowerBound })
        for s in spans {
            let len = s.upperBound - s.lowerBound
            if roll <= len { return s.lowerBound + roll }
            roll -= len
        }
        return spans.last!.upperBound
    }

    private mutating func farSpot() -> Double {
        for _ in 0..<8 {
            let s = randomSpot()
            if abs(s - x) > 80, abs(s - x) < 500 { return s }
        }
        return randomSpot()
    }

    private mutating func random(_ r: ClosedRange<Double>) -> Double { Double.random(in: r, using: &rng) }
    private mutating func chance(_ p: Double) -> Bool { random(0...1) < p }

    // MARK: Appearance

    var pose: Pose {
        var p = Pose()
        p.gaze = gaze
        p.eyes = clock >= nextBlink && clock < nextBlink + 0.15 ? .closed : .open
        p.earTwitch = clock >= nextEar && clock < nextEar + 0.18
        let flicking = clock >= tailBurst
        p.tail = Int((sin(clock * (flicking ? 8 : 1.3)) * (flicking ? 2 : 1)).rounded())

        switch state {
        case .walk, .run, .stalk:
            p.kind = state == .stalk ? .crouch : .stand
            p.step = Int(stridePhase * Double(Sprites.steps)) % Sprites.steps
            p.stride = stride
        case .crouch:
            p.kind = .crouch
            p.alt = sin(clock * 28) > 0
        case .pounce: p.kind = .leap; p.tail = 0
        case .sit: p.kind = .sit
        case .look:
            p.kind = .sit
            if gaze == 0 { p.gaze = Int((sin(elapsed * 1.7) * 1.4).rounded()) }
        case .groom:
            p.kind = .groom
            p.eyes = .closed
            p.gaze = 0
            // Licks come in bursts with short breaks.
            p.alt = sin(elapsed * 9) > 0 && elapsed.truncatingRemainder(dividingBy: 3) < 2.2
        case .stretch: p.kind = .stretch; p.eyes = .closed; p.gaze = 0; p.alt = elapsed > duration * 0.35
        case .nap:
            p.kind = .nap; p.eyes = .closed; p.gaze = 0; p.tail = 0
            p.alt = sin(elapsed * 1.6) > 0.2
        case .petted: p.kind = .sit; p.eyes = .happy; p.gaze = 0; p.alt = sin(elapsed * 9) > 0
        }
        p.gaze = min(1, max(-1, p.gaze))
        return p
    }
}
