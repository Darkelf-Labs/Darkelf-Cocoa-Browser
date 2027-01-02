import AppKit
let args = CommandLine.arguments
let icon = NSImage(contentsOfFile: args[2])!
if args[1] == "icon" {
    guard NSWorkspace.shared.setIcon(icon, forFile: args[3], options: []) else {
        fatalError("Finder could not set the disk image icon")
    }
} else {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 660, pixelsHigh: 430,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let green = NSColor(srgbRed: 0.27, green: 0.94, blue: 0.52, alpha: 1)
    let dark = NSColor(srgbRed: 0.035, green: 0.05, blue: 0.06, alpha: 1)
    let forest = NSColor(srgbRed: 0.04, green: 0.19, blue: 0.13, alpha: 1)
    NSGradient(starting: dark, ending: forest)!.draw(in: NSMakeRect(0,0,660,430), angle: 68)
    func label(_ text: String, _ y: CGFloat, _ size: CGFloat, _ color: NSColor) {
        let attrs: [NSAttributedString.Key:Any] = [.font: NSFont.systemFont(ofSize: size, weight: .semibold), .foregroundColor:color]
        let s = text as NSString
        s.draw(at: NSPoint(x: (660-s.size(withAttributes:attrs).width)/2, y:y), withAttributes:attrs)
    }
    icon.draw(in: NSMakeRect(302,364,56,56))
    label("Darkelf Cocoa 8.0.7", 326, 24, .white)
    label("→", 183, 54, green)
    label("Drag Darkelf to Applications", 66, 17, .white)
    label("macOS  •  Apple Silicon", 38, 13, green)
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[3]))
}
