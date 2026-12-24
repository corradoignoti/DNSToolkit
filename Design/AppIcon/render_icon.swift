// Renders the DNSToolkit app icon ("hops and signal" concept) as opaque
// 1024x1024 PNGs:
// - AppIcon.appiconset: light, dark and tinted appearances.
// - dnstoolkiticon.imageset: the light appearance at 1x/2x/3x, shown in AboutView.
//
// Usage (from the repository root):
//   swift Design/AppIcon/render_icon.swift ios/DNSToolkit/Assets.xcassets
//
// Output file names match the ones referenced by each set's Contents.json.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Palette {
    let bgTop: CGColor, bgBottom: CGColor
    let hop: CGColor, link: CGColor, target: CGColor, wave: CGColor
}

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

let palettes: [String: Palette] = [
    "light": Palette(bgTop: rgb(0x3D8BFF), bgBottom: rgb(0x1636B4), hop: rgb(0xFFFFFF),
                     link: rgb(0xFFFFFF, 0.55), target: rgb(0xFF9F0A), wave: rgb(0xFFFFFF)),
    "dark": Palette(bgTop: rgb(0x1B2235), bgBottom: rgb(0x05070D), hop: rgb(0x7DBBFF),
                    link: rgb(0x7DBBFF, 0.5), target: rgb(0xFF9F0A), wave: rgb(0x7DBBFF)),
    "tinted": Palette(bgTop: rgb(0x000000), bgBottom: rgb(0x000000), hop: rgb(0xC4C4C4),
                      link: rgb(0xC4C4C4, 0.5), target: rgb(0xFFFFFF), wave: rgb(0xFFFFFF)),
]

let size = 1024
// Layout in SVG-like coordinates (y down), shifted so the glyph is optically centered.
let dx: CGFloat = -65, dy: CGFloat = 14
let hops: [CGPoint] = [CGPoint(x: 230, y: 790), CGPoint(x: 390, y: 640), CGPoint(x: 550, y: 710)]
    .map { CGPoint(x: $0.x + dx, y: $0.y + dy) }
let target = CGPoint(x: 700 + dx, y: 430 + dy)

func render(_ name: String, _ p: Palette, to url: URL) {
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    // Flip to y-down coordinates.
    ctx.translateBy(x: 0, y: CGFloat(size)); ctx.scaleBy(x: 1, y: -1)

    let gradient = CGGradient(colorsSpace: nil, colors: [p.bgTop, p.bgBottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size), options: [])

    ctx.setLineCap(.round); ctx.setLineJoin(.round)

    // Links between hops.
    ctx.setStrokeColor(p.link); ctx.setLineWidth(30)
    ctx.move(to: hops[0]); for h in hops.dropFirst() { ctx.addLine(to: h) }; ctx.addLine(to: target)
    ctx.strokePath()

    // Signal waves around the target (from up to right).
    for (radius, alpha) in [(CGFloat(150), CGFloat(1)), (CGFloat(250), CGFloat(0.5))] {
        ctx.setStrokeColor(p.wave.copy(alpha: alpha)!); ctx.setLineWidth(42)
        ctx.addArc(center: target, radius: radius, startAngle: -.pi / 2, endAngle: 0, clockwise: false)
        ctx.strokePath()
    }

    // Hop nodes and target.
    ctx.setFillColor(p.hop)
    for h in hops { ctx.fillEllipse(in: CGRect(x: h.x - 48, y: h.y - 48, width: 96, height: 96)) }
    ctx.setFillColor(p.target)
    ctx.fillEllipse(in: CGRect(x: target.x - 70, y: target.y - 70, width: 140, height: 140))

    let image = ctx.makeImage()!
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

let assetsDir = URL(fileURLWithPath: CommandLine.arguments[1])
let appIconDir = assetsDir.appendingPathComponent("AppIcon.appiconset")
for (name, p) in palettes {
    render(name, p, to: appIconDir.appendingPathComponent("DNSToolkitIcon_glass_\(name).png"))
}

let aboutIconDir = assetsDir.appendingPathComponent("dnstoolkiticon.imageset")
for suffix in ["", "@2x", "@3x"] {
    render("light", palettes["light"]!, to: aboutIconDir.appendingPathComponent("DNSToolkitIcon_glass\(suffix).png"))
}
