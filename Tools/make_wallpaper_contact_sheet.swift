import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let artworkDir = "Resources/Artwork"
let outPath = "LIQUID_CHROME_WALLPAPERS_CONTACT_SHEET.png"

let files = [
    ("lc_wp_01.jpg", "Liquid Chrome 01 — Crest"),
    ("lc_wp_02.jpg", "Liquid Chrome 02 — Waves"),
    ("lc_wp_03.jpg", "Liquid Chrome 03 — Spine"),
    ("lc_wp_04.jpg", "Liquid Chrome 04 — Rings"),
    ("lc_wp_05.jpg", "Liquid Chrome 05 — Ripples"),
    ("lc_wp_06.jpg", "Liquid Chrome 06 — Wings"),
    ("lc_wp_07.jpg", "Liquid Chrome 07 — Crown"),
    ("lc_wp_08.jpg", "Liquid Chrome 08 — Droplets"),
    ("lc_wp_09.jpg", "Liquid Chrome 09 — Knot"),
    ("lc_wp_10.jpg", "Liquid Chrome 10 — Orbit"),
]

let fm = FileManager.default
var entries: [(String, String, CGImage, String)] = []

for (name, title) in files {
    let url = URL(fileURLWithPath: artworkDir).appendingPathComponent(name)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { continue }
    let bytes = ((try? fm.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.intValue ?? 0
    entries.append((name, title, img, "\(img.width)×\(img.height) px • \(bytes / 1024) KB"))
}

let cols = 5
let rows = max(1, (entries.count + cols - 1) / cols)
let cellW = 360
let cellH = 620
let sheetW = cols * cellW + 40
let sheetH = rows * cellH + 100

let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: sheetW, height: sheetH, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("Context failed") }

ctx.setFillColor(CGColor(red: 0.039, green: 0.039, blue: 0.047, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: sheetW, height: sheetH))

let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = nsCtx

let headerAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 28, weight: .bold),
    .foregroundColor: NSColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1),
]
NSString(string: "FontBat — Liquid Chrome Wallpapers Contact Sheet (\(entries.count) designs)").draw(
    at: NSPoint(x: 32, y: CGFloat(sheetH - 64)), withAttributes: headerAttrs
)

for (i, e) in entries.enumerated() {
    let col = i % cols
    let row = i / cols
    let x = 20 + col * cellW
    let y = sheetH - 90 - (row + 1) * cellH
    let card = CGRect(x: x + 12, y: y + 12, width: cellW - 24, height: cellH - 24)
    ctx.setFillColor(CGColor(red: 0.08, green: 0.08, blue: 0.095, alpha: 1))
    ctx.fill(card)
    ctx.setStrokeColor(CGColor(red: 0.21, green: 0.21, blue: 0.24, alpha: 1))
    ctx.setLineWidth(2)
    ctx.stroke(card)

    let area = CGRect(x: card.minX + 12, y: card.minY + 62, width: card.width - 24, height: card.height - 74)
    let fit = min(area.width / CGFloat(e.2.width), area.height / CGFloat(e.2.height))
    let dw = CGFloat(e.2.width) * fit
    let dh = CGFloat(e.2.height) * fit
    ctx.draw(e.2, in: CGRect(x: area.midX - dw / 2, y: area.midY - dh / 2, width: dw, height: dh))

    let nameAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 15, weight: .semibold),
        .foregroundColor: NSColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1),
    ]
    let metaAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 12, weight: .regular),
        .foregroundColor: NSColor(red: 0.58, green: 0.58, blue: 0.62, alpha: 1),
    ]
    NSString(string: e.1).draw(at: NSPoint(x: card.minX + 14, y: card.minY + 34), withAttributes: nameAttrs)
    NSString(string: e.3).draw(at: NSPoint(x: card.minX + 14, y: card.minY + 14), withAttributes: metaAttrs)
}

NSGraphicsContext.restoreGraphicsState()
if let img = ctx.makeImage(),
   let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, UTType.png.identifier as CFString, 1, nil) {
    CGImageDestinationAddImage(dest, img, nil)
    CGImageDestinationFinalize(dest)
    print("OK CONTACT SHEET: \(outPath) (\(entries.count) wallpapers)")
}
