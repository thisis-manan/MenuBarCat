import AppKit
import ServiceManagement

/// AppKit normally pushes windows out from under the menu bar; this one belongs there.
final class BarPanel: NSPanel {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    override var canBecomeKey: Bool { false }
}

final class CatView: NSView {
    var onDown: (NSEvent) -> Void = { _ in }
    var onDrag: (NSEvent) -> Void = { _ in }
    var onUp: (NSEvent) -> Void = { _ in }
    var onMenu: () -> Void = {}
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        event.modifierFlags.contains(.control) ? onMenu() : onDown(event)
    }
    override func mouseDragged(with event: NSEvent) { onDrag(event) }
    override func mouseUp(with event: NSEvent) { onUp(event) }
    override func rightMouseDown(with event: NSEvent) { onMenu() }
}

final class CatController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let panel = BarPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let view = CatView()
    private let cat = CALayer()
    private let bed = CALayer()
    private let bedRim = CALayer()
    private let menu = NSMenu()
    private var bedFrame = CGRect.zero   // in panel coordinates
    private var bedGrab: (mouse: Double, bed: Double)?   // set while the button is down on the bed
    private var bedDragged = false
    private var lift = 0.0           // eases the cat up into the bed and back down
    private var brain: CatBrain!
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var nextZed = 0.0
    private var shownPose: Pose?
    private var nextBarCheck = 0.0
    private var barVisible = true

    private var breed: Breed {
        get { UserDefaults.standard.string(forKey: "breed").flatMap(Breed.init) ?? .orange }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "breed"); shownPose = nil }
    }
    private enum Size: String, CaseIterable {
        case small, medium, large
        var scale: Double { self == .small ? 1 : self == .medium ? 1.25 : 1.5 }
    }
    private var fitting = Size.allCases
    private var chosenSize: Size {
        get { UserDefaults.standard.string(forKey: "size").flatMap(Size.init) ?? (UserDefaults.standard.bool(forKey: "small") ? .small : .large) }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "size"); layoutOnScreen() }
    }
    /// The chosen size, or the largest that fits this menu bar.
    private var shownSize: Size { fitting.contains(chosenSize) ? chosenSize : fitting.last! }

    /// Medium is 2.5 device pixels per sprite pixel, so nearest-neighbour would look uneven. Drawing it at
    /// exactly twice that and letting the layer halve it keeps every sprite pixel the same size.
    private var detail: Int { shownSize == .medium ? 5 : 1 }

    private var hidden: Bool {
        get { UserDefaults.standard.bool(forKey: "hidden") }
        set { UserDefaults.standard.set(newValue, forKey: "hidden") }
    }
    private var chasesCursor: Bool {
        get { UserDefaults.standard.object(forKey: "chasesCursor") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "chasesCursor"); brain.chasesCursor = newValue }
    }
    private var showInFullScreen: Bool {
        get { UserDefaults.standard.object(forKey: "showInFullScreen") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "showInFullScreen"); applySpaces() }
    }
    private let size = CGSize(width: Sprites.width, height: Sprites.height)

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        applySpaces()
        view.wantsLayer = true
        view.layer?.masksToBounds = true
        cat.magnificationFilter = .nearest
        cat.bounds.size = size
        cat.anchorPoint = CGPoint(x: 0.5, y: 0)
        makeBed()   // bed, then cat, then the bed's near rim
        panel.contentView = view
        view.onDown = { [weak self] in self?.mouseDown(at: $0.locationInWindow) }
        view.onDrag = { [weak self] in self?.dragBed(to: $0.locationInWindow.x) }
        view.onUp = { [weak self] _ in self?.mouseUp() }
        view.onMenu = { [weak self] in self?.showMenu() }

        layoutOnScreen()
        brain.chasesCursor = chasesCursor
        if CommandLine.arguments.contains("--bedtime") {   // start by going to bed, handy for checking the artwork
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.brain.goToBed() }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(layoutOnScreen),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        tick()
    }

    @objc private func layoutOnScreen() {
        guard let screen = NSScreen.screens.first else { return }   // the one with the menu bar
        let f = screen.frame
        var bar = f.maxY - screen.visibleFrame.maxY
        if bar < 10 { bar = max(screen.safeAreaInsets.top, NSStatusBar.system.thickness) }   // auto-hidden bar
        panel.setFrame(NSRect(x: f.minX, y: f.maxY - bar, width: f.width, height: bar), display: true)

        var notch: ClosedRange<Double>?
        if let l = screen.auxiliaryTopLeftArea, let r = screen.auxiliaryTopRightArea, r.minX > l.maxX {
            notch = Double(l.maxX - f.minX)...Double(r.minX - f.minX)
        }
        fitting = Size.allCases.filter {
            $0 == .small || (bar >= size.height * $0.scale + 1 && screen.backingScaleFactor >= 2)
        }
        shownPose = nil
        let track = Track(width: f.width, notch: notch, scale: shownSize.scale)
        if brain == nil { brain = CatBrain(track: track, seed: .random(in: 0 ... .max)) } else { brain.setTrack(track) }
        placeBed()
        panel.orderFrontRegardless()
    }

    private func applySpaces() {
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, showInFullScreen ? .fullScreenAuxiliary : .fullScreenNone]
        panel.orderFrontRegardless()
    }

    /// Full-screen apps and auto-hide can slide the menu bar away; the cat goes with it.
    private func menuBarIsShowing() -> Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]],
              let screen = NSScreen.screens.first else { return true }
        return windows.contains { w in
            guard w[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.mainMenuWindow)),
                  let dict = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: dict) else { return false }
            return r.minX == 0 && r.minY > -5 && r.minY < 5 && r.width >= screen.frame.width && r.height < 80
        }
    }

    private func makeBed() {
        for (layer, grid) in [(bed, Sprites.bed), (bedRim, Sprites.bedFront)] {
            layer.magnificationFilter = .nearest
            layer.anchorPoint = .zero
            layer.bounds.size = CGSize(width: grid[0].count, height: grid.count)
        }
        bedRim.isHidden = true
        view.layer?.addSublayer(bed)
        view.layer?.addSublayer(cat)
        view.layer?.addSublayer(bedRim)
        menu.delegate = self
    }

    private var ground: Double { min(2, max(0, (panel.frame.height - size.height * brain.track.scale) / 2)).rounded(.down) }

    /// The bed is part of this window rather than a status item, because macOS hides status items on a full bar.
    private func placeBed() {
        let track = brain.track
        let bedSize = CGSize(width: bed.bounds.width * track.scale, height: bed.bounds.height * track.scale)
        let half = bedSize.width / 2 + 2
        let usual = track.notch.map { $0.lowerBound - half } ?? track.width * 0.55
        let wanted = UserDefaults.standard.object(forKey: "bedX") as? Double ?? usual
        let x = track.nearestRest(wanted, margin: half).rounded()
        bedFrame = CGRect(origin: CGPoint(x: x - bedSize.width / 2, y: ground), size: bedSize)
        brain.setBed(x)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (layer, grid) in [(bed, Sprites.bed), (bedRim, Sprites.bedFront)] {
            layer.contents = Sprites.image(grid: grid, detail: detail)
            layer.position = bedFrame.origin
            layer.transform = CATransform3DMakeScale(track.scale, track.scale, 1)
        }
        CATransaction.commit()
    }

    // MARK: Frame loop

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(now - lastTick, 0.25)   // don't jump after the Mac wakes from sleep
        lastTick = now

        if now > nextBarCheck {
            nextBarCheck = now + 0.5
            barVisible = menuBarIsShowing()
            panel.alphaValue = barVisible ? 1 : 0
        }
        let mouse = NSEvent.mouseLocation
        let bar = panel.frame
        let near = mouse.y > bar.minY - 45 && mouse.x >= bar.minX && mouse.x <= bar.maxX && mouse.y <= bar.maxY + 1
        brain.update(dt: dt, cursor: near ? mouse.x - bar.minX : nil)
        draw()

        // Only the cat and its bed are clickable; the rest of the bar stays click-through.
        let local = CGPoint(x: mouse.x - bar.minX, y: mouse.y - bar.minY)
        let over = barVisible && (bedGrab != nil || overBed(local) || overCat(local))
        if panel.ignoresMouseEvents == over { panel.ignoresMouseEvents = !over }

        if barVisible, !hidden, brain.state == .nap, now > nextZed {
            nextZed = now + 2.5
            float(Sprites.zed, seconds: 2.4, drift: 5)
        }

        let fps: Double = !barVisible ? 2 : lift > 0 && !brain.inBed ? 30 : brain.isMoving || near ? 30 : brain.state == .nap ? 6 : 12
        let timer = Timer(timeInterval: 1 / fps, repeats: false) { [weak self] _ in self?.tick() }
        timer.tolerance = 0.1 / fps
        RunLoop.main.add(timer, forMode: .common)   // keeps moving while menus are open
    }

    private func draw() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let pose = brain.pose
        if pose != shownPose {
            cat.contents = Sprites.image(pose, breed, detail: detail)
            shownPose = pose
        }
        let scale = panel.backingScaleFactor
        let headroom = max(0, panel.frame.height - size.height * brain.track.scale - ground)
        cat.isHidden = hidden
        bedRim.isHidden = !brain.inBed || hidden
        let wantedLift = brain.inBed ? 3 * brain.track.scale : 0
        lift = abs(wantedLift - lift) < 0.5 ? wantedLift : lift + (wantedLift - lift) * 0.4
        let y = ground + lift + brain.altitude * min(9, headroom + 1)
        let half = size.width * brain.track.scale / 2   // snap the edge, not the centre, to device pixels
        cat.position = CGPoint(x: ((brain.x - half) * scale).rounded() / scale + half, y: (y * scale).rounded() / scale)
        cat.transform = CATransform3DMakeScale(brain.facing * brain.track.scale, brain.track.scale, 1)
        CATransaction.commit()
    }

    /// A small sprite that drifts up from the cat's head and fades.
    private func float(_ grid: [String], seconds: Double, drift: Double, offset: Double = 0) {
        let layer = CALayer()
        layer.contents = Sprites.image(grid: grid)
        layer.magnificationFilter = .nearest
        layer.bounds.size = CGSize(width: grid[0].count, height: grid.count)
        let start = CGPoint(x: brain.x + brain.facing * (12 + offset) * brain.track.scale, y: panel.frame.height * 0.5)
        layer.position = start
        layer.opacity = 0
        let move = CABasicAnimation(keyPath: "position")
        move.fromValue = start
        move.toValue = CGPoint(x: start.x + brain.facing * drift, y: panel.frame.height - 4)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        let group = CAAnimationGroup()
        group.animations = [move, fade]
        group.duration = seconds
        CATransaction.begin()
        CATransaction.setCompletionBlock { layer.removeFromSuperlayer() }
        view.layer?.addSublayer(layer)
        layer.add(group, forKey: nil)
        CATransaction.commit()
    }

    // MARK: Interaction

    private static let bedShape = Canvas(grid: Sprites.bed)
    private func overBed(_ p: CGPoint) -> Bool { Self.bedShape.isDrawn(at: p, in: bedFrame) }

    /// Forgiving while the cat is up and about, exact while it sleeps in the bed.
    private func overCat(_ p: CGPoint) -> Bool {
        guard !hidden, cat.frame.insetBy(dx: 3, dy: 0).contains(p) else { return false }
        return !brain.inBed || Sprites.render(brain.pose).isDrawn(at: p, in: cat.frame)
    }

    private func mouseDown(at p: CGPoint) {
        // An awake cat stands in front of the bed; a sleeping one lies in it.
        if overCat(p), !brain.inBed || !overBed(p) { return pet() }
        guard overBed(p) else { return }
        bedGrab = (p.x, bedFrame.midX)
        bedDragged = false
    }

    private func dragBed(to x: Double) {
        guard let grab = bedGrab, bedDragged || abs(x - grab.mouse) > 3 else { return }
        bedDragged = true
        UserDefaults.standard.set(grab.bed + x - grab.mouse, forKey: "bedX")
        placeBed()
    }

    private func mouseUp() {
        guard bedGrab != nil else { return }
        bedGrab = nil
        if !bedDragged { showMenu() }
    }

    private func pet() {
        guard brain.pet() else { return }
        for i in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.3) { [weak self] in
                self?.float(Sprites.heart, seconds: 1.2, drift: 3, offset: [0, -22, 5][i])
            }
        }
    }

    /// Drops down from whichever of the bed and the cat was clicked, like any other menu bar menu.
    private func showMenu() {
        let p = view.convert(panel.mouseLocationOutsideOfEventStream, from: nil), x = p.x
        guard overBed(p) || overCat(p) else { return }
        menu.popUp(positioning: nil, at: CGPoint(x: x - 16, y: -4), in: view)
    }

    /// Rebuilt on every opening so titles and tick marks are current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, on: Bool = false) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            item.state = on ? .on : .off
        }
        if !hidden {
            let resting = brain.state == .nap || brain.headingToBed
            add(resting ? "Wake Up" : "Go to Bed", resting ? #selector(wakeCat) : #selector(sendToBed))
        }
        add(hidden ? "Show Cat" : "Hide Cat", #selector(toggleHidden))
        menu.addItem(.separator())

        let cats = NSMenu()
        for b in Breed.allCases {
            let item = cats.addItem(withTitle: b.rawValue, action: #selector(chooseBreed), keyEquivalent: "")
            item.target = self
            item.representedObject = b.rawValue
            item.state = b == breed ? .on : .off
            item.image = NSImage(cgImage: Sprites.image(Pose(kind: .sit), b), size: size)
        }
        menu.addItem(withTitle: "Cat Color", action: nil, keyEquivalent: "").submenu = cats
        let sizes = NSMenu()
        for option in Size.allCases {
            // An item without an action is greyed out: that size is too tall for this menu bar.
            let item = sizes.addItem(withTitle: option.rawValue.capitalized,
                                     action: fitting.contains(option) ? #selector(chooseSize) : nil, keyEquivalent: "")
            item.target = self
            item.representedObject = option.rawValue
            item.state = option == shownSize ? .on : .off
        }
        menu.addItem(withTitle: "Size", action: nil, keyEquivalent: "").submenu = sizes
        add("Chase Cursor", #selector(toggleChase), on: chasesCursor)
        add("Show in Full Screen", #selector(toggleFullScreen), on: showInFullScreen)
        add("Launch at Login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Menu Bar Cat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "").target = NSApp
    }

    @objc private func sendToBed() { brain.goToBed() }
    @objc private func wakeCat() { brain.wake() }
    @objc private func chooseSize(_ item: NSMenuItem) {
        if let s = (item.representedObject as? String).flatMap(Size.init) { chosenSize = s }
    }

    @objc private func toggleHidden() { hidden.toggle() }
    @objc private func toggleChase() { chasesCursor.toggle() }

    @objc private func chooseBreed(_ item: NSMenuItem) {
        if let b = (item.representedObject as? String).flatMap(Breed.init) { breed = b }
    }

    @objc private func toggleFullScreen() { showInFullScreen.toggle() }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }
}
