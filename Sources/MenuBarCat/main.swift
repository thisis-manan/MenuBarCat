import AppKit

let args = CommandLine.arguments
if args.contains("--self-check") { runSelfCheck() }
if let i = args.firstIndex(of: "--render-sprites") {
    guard i + 1 < args.count else { print("usage: MenuBarCat --render-sprites <dir>"); exit(2) }
    renderSprites(to: args[i + 1])
}
if let i = args.firstIndex(of: "--render-art") {
    guard i + 1 < args.count else { print("usage: MenuBarCat --render-art <dir>"); exit(2) }
    renderArt(to: args[i + 1])
}

let app = NSApplication.shared
let controller = CatController()
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
