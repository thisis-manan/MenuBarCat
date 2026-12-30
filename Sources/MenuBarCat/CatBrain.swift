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

/// A treat or a ball of yarn, lying or rolling on the track.
struct Prop {
    enum Kind { case treat, yarn }
    let kind: Kind
    var x: Double
    var velocity = 0.0
    let span: ClosedRange<Double>   // never leaves this stretch, so it can't hide behind the notch
    var batsLeft = 0
    var age = 0.0
}

struct CatBrain {
    enum State: String, CaseIterable { case walk, run, stalk, sit, look, groom, stretch, nap, crouch, pounce, petted, eat }

    private(set) var state = State.sit
    private(set) var x: Double
    private(set) var altitude = 0.0
    private(set) var facing = 1.0
    private(set) var energy: Double
    private(set) var track: Track
    private(set) var inBed = false
    private(set) var headingToBed = false
    private(set) var bed: Double?    // centre of the bed, if there is one the cat can reach
    private(set) var prop: Prop?
    var chasesCursor = true
    var liveliness = 1.0     // below 1 the cat is drowsy, above 1 it is restless
    var affection = 0.0      // 0...1; a fond cat plays with the pointer more often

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

    init(track: Track, seed: UInt64, energy: Double = 0.8) {
        self.track = track
        self.energy = energy
        rng = SeededRandom(state: seed)
        x = 0
        x = randomSpot()
    }

    var isMoving: Bool { [.walk, .run, .stalk, .pounce, .crouch].contains(state) }

    mutating func setTrack(_ new: Track) {
        guard new != track else { return }
        track = new
        prop = nil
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
        prop = nil
        longSleep = true
        if inBed { duration = elapsed + random(300...600); return }
        guard let b = bed else {
            if track.canRest(x) { enter(.nap, for: 300...600) }
            return
        }
        chasing = false
        begin(.run, to: b, speed: 60)
        headingToBed = true
    }

    mutating func wake() {
        if state == .nap { enter(.stretch, for: 1.6...2.4) } else { headingToBed = false }
        energy = max(energy, 0.7)
    }

    /// Good news, such as being plugged in: ends an ordinary nap, but not a sleep the user asked for.
    mutating func perkUp() {
        guard !(longSleep && (state == .nap || headingToBed)) else { return }
        if state == .nap { wake() }
        energy = max(energy, 0.7)
    }

    // MARK: Treats and yarn

    mutating func giveTreat() {
        let span = currentSpan
        // A short run away if there is room, otherwise the far end of this stretch.
        var spot = abs(span.lowerBound - x) > abs(span.upperBound - x) ? span.lowerBound : span.upperBound
        for _ in 0..<12 {
            let s = random(span)
            if (60...220).contains(abs(s - x)) { spot = s; break }
        }
        present(Prop(kind: .treat, x: spot, span: span))
    }

    mutating func throwYarn() {
        let span = currentSpan
        let away = x < (span.lowerBound + span.upperBound) / 2 ? 1.0 : -1.0   // towards the roomier side
        let start = min(max(x + away * reach, span.lowerBound), span.upperBound)
        present(Prop(kind: .yarn, x: start, velocity: away * random(110...160), span: span, batsLeft: chance(0.5) ? 2 : 3))
    }

    private var currentSpan: ClosedRange<Double> {
        let near = track.nearestRest(x)
        return track.restable.first { $0.contains(near) }!
    }

    /// How far from the cat's centre its mouth and paws are.
    private var reach: Double { 14 * track.scale }

    private mutating func present(_ new: Prop) {
        prop = new
        if state == .nap { enter(.stretch, for: 1...1.4) } else if state != .pounce { pursue() }
    }

    private mutating func pursue() {
        guard let p = prop else { return }
        begin(.run, to: besideProp(p), speed: random(60...85))
        chasing = p.kind == .yarn
    }

    /// The spot on the cat's side of the prop, or the other side if that one is behind the notch.
    private func besideProp(_ p: Prop) -> Double {
        let side = p.x > x ? -1.0 : 1.0
        let near = p.x + side * reach
        return track.canRest(near) ? near : track.nearestRest(p.x - side * reach)
    }

    private mutating func rollProp(_ dt: Double) {
        guard var p = prop else { return }
        p.age += dt
        if p.kind == .yarn {
            if p.age > 60 { prop = nil; return }   // out of luck; forget about it
            p.velocity = (p.velocity > 0 ? 1 : -1) * max(0, abs(p.velocity) - 70 * dt)
            p.x += p.velocity * dt
            if !p.span.contains(p.x) {
                p.x = min(max(p.x, p.span.lowerBound), p.span.upperBound)
                p.velocity *= -0.6
            }
        }
        prop = p
    }

    /// After a leap or a dash: knock the yarn away if it is within reach.
    private mutating func bat() {
        guard var p = prop, p.kind == .yarn else { return enter(.look, for: 0.3...0.6) }
        if abs(p.x - x) < reach * 1.8 {
            let away = p.x > x ? 1.0 : -1.0
            facing = away
            p.velocity = away * random(80...140)
            p.batsLeft -= 1
            prop = p
        }
        enter(.look, for: p.batsLeft > 0 ? 0.3...0.7 : 1.5...2.5)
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

        rollProp(dt)
        noticeCursor()

        switch state {
        case .walk, .run, .stalk: travel(dt)
        case .crouch:
            guard elapsed > duration else { break }
            // Yarn may have rolled on in the meantime, but a leap only reaches so far.
            if let p = prop { target = track.nearestRest(x + min(45, max(-45, besideProp(p) - x))) }
            if abs(target - x) > 1 { facing = target > x ? 1 : -1 }
            leapFrom = x
            enter(.pounce, for: 0.45...0.45)
        case .pounce:
            let t = min(1, elapsed / duration)
            let before = x
            x = leapFrom + (target - leapFrom) * t
            velocity = (x - before) / max(dt, 0.001)
            altitude = sin(.pi * t)
            if t >= 1 {
                altitude = 0
                interestCooldown = random(15...45)
                if prop?.kind == .treat { pursue() } else if prop != nil { bat() } else { enter(.look, for: 1...3) }
            }
        default: if elapsed > duration { chooseNext() }
        }
    }

    private mutating func noticeCursor() {
        gaze = 0
        guard !headingToBed, prop == nil else { return }
        guard let c = cursor, clock - cursorMoved < 3, abs(c - x) < 170 else { return }
        let awakeAndStill = [.sit, .look, .groom].contains(state)
        if awakeAndStill {
            if abs(c - x) > 22 { facing = c > x ? 1 : -1 }
            gaze = abs(c - x) < 10 ? 0 : 1
        }
        if chasing, state == .run || state == .stalk { target = besideCursor(c) }

        guard interestCooldown <= 0, awakeAndStill || state == .walk, track.canRest(x) else { return }
        interestCooldown = random(5...10)
        let playful = chasesCursor && chance(0.25 + 0.4 * energy + 0.2 * affection) && energy > 0.2 && abs(besideCursor(c) - x) > 25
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
        if let p = prop { target = besideProp(p) }   // yarn keeps rolling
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
        if let p = prop {
            guard p.kind == .treat else { return bat() }
            facing = p.x > x ? 1 : -1
            return enter(.eat, for: 2.6...3.4)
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
        case .eat:
            prop = nil
            return enter(.groom, for: 2...4)   // licks its lips
        case _ where prop != nil:
            if prop?.kind == .yarn, prop?.batsLeft ?? 0 <= 0 { prop = nil; break }   // bored of it now
            return pursue()
        case .stretch where chance(0.6): return wander()
        default: break
        }
        // Weights shift with energy: lively cats roam, tired cats settle.
        let drowsy = max(0, 1 - liveliness)
        let options: [(State, Double)] = [
            (.walk, (4 + 4 * energy) * liveliness),
            (.run, energy > 0.35 ? 1.6 * energy * liveliness : 0),
            (.sit, state == .sit ? 0.5 : 2.5),
            (.look, state == .look ? 0.3 : 1.5),
            (.groom, state == .groom ? 0 : 1.8),
            (.stretch, state == .stretch ? 0 : 0.5),
            (.nap, (energy < 0.75 ? 9 * pow(1 - energy, 2) / liveliness : 0) + 4 * drowsy),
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
            longSleep = false
            if let b = bed, chance(0.8) {
                begin(.walk, to: b, speed: random(22...32))
                headingToBed = true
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
        case .eat: p.kind = .eat; p.eyes = .closed; p.gaze = 0; p.alt = sin(elapsed * 11) > 0
        case .petted: p.kind = .sit; p.eyes = .happy; p.gaze = 0; p.alt = sin(elapsed * 9) > 0
        }
        p.gaze = min(1, max(-1, p.gaze))
        return p
    }
}
