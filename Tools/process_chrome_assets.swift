import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct AssetSpec {
    let sourceName: String
    let destFolder: String
    let destName: String
    let maxDimension: Int
    let cropMargin: Double
    let isDarkBackdropCutout: Bool
}

let artifactDir = "/Users/linhpq/.gemini/antigravity/brain/76f87b92-f835-4766-868c-8e4fb816fcdc"
let catalogRoot = "/Users/linhpq/Documents/dev/native/FontBat/Resources/Assets.xcassets/Cybersigilism"
let contactSheetOut = "/Users/linhpq/Documents/dev/native/FontBat/CHROME_CYBERSIGILISM_CONTACT_SHEET.png"

let specs: [AssetSpec] = [
    AssetSpec(sourceName: "brand_wordmark_1798451386054.jpg", destFolder: "Branding", destName: "FontBatWordmark", maxDimension: 1400, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "brand_sigil_1798451385959.jpg", destFolder: "Branding", destName: "FontBatSigil", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_01_1798451384301.jpg", destFolder: "Sculptures", destName: "Hero01", maxDimension: 1280, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_02_1798452717894.jpg", destFolder: "Sculptures", destName: "Hero02", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_03_1798451389962.jpg", destFolder: "Sculptures", destName: "Hero03", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_04_1798451388320.jpg", destFolder: "Sculptures", destName: "Hero04", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_05_1798451388078.jpg", destFolder: "Sculptures", destName: "Hero05", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "hero_06_1798452827717.jpg", destFolder: "Sculptures", destName: "Hero06", maxDimension: 1024, cropMargin: 0.03, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "fonts_chrome_cybersigilism_1798452839287.jpg", destFolder: "ModuleArtwork", destName: "ModuleFonts", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "module_keyboard_1798451393624.jpg", destFolder: "ModuleArtwork", destName: "ModuleKeyboard", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "widgets_chrome_cybersigilism_v2_1798452851610.jpg", destFolder: "ModuleArtwork", destName: "ModuleWidgets", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "wallpapers_chrome_cybersigilism_1798452886754.jpg", destFolder: "ModuleArtwork", destName: "ModuleWallpapers", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "app_icons_chrome_cybersigilism_1798452886909.jpg", destFolder: "ModuleArtwork", destName: "ModuleIcons", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
    AssetSpec(sourceName: "module_themes_1798451395421.jpg", destFolder: "ModuleArtwork", destName: "ModuleThemes", maxDimension: 960, cropMargin: 0.02, isDarkBackdropCutout: true),
]

let fm = FileManager.default

func writeJSON(_ obj: [String: Any], to url: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: url)
}

func ensureFolderContents(_ url: URL, providesNamespace: Bool = false) throws {
    try fm.createDirectory(at: url, withIntermediateDirectories: true)
    var info: [String: Any] = ["info": ["author": "xcode", "version": 1]]
    if providesNamespace {
        info["properties"] = ["provides-namespace": false]
    }
    try writeJSON(info, to: url.appendingPathComponent("Contents.json"))
}

/// Flood-fills exterior near-black background pixels so dark reflection bands inside chrome stay solid.
func extractExteriorBlackAlpha(image: CGImage) -> (CGImage, CGRect) {
    let width = image.width
    let height = image.height
    let bytesPerPixel = 4
    let bytesPerRow = width * bytesPerPixel
    var buffer = [UInt8](repeating: 0, count: height * bytesPerRow)

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &buffer,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        return (image, CGRect(x: 0, y: 0, width: width, height: height))
    }
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

    let count = width * height
    var visited = [Bool](repeating: false, count: count)
    var isExteriorBg = [Bool](repeating: false, count: count)
    var queue = [Int]()
    queue.reserveCapacity(count / 4)

    let threshold = 16 // pure black JPEG compression tolerance

    @inline(__always)
    func isDark(_ idx: Int) -> Bool {
        let o = idx * 4
        return Int(buffer[o]) <= threshold && Int(buffer[o + 1]) <= threshold && Int(buffer[o + 2]) <= threshold
    }

    func enqueue(_ x: Int, _ y: Int) {
        let idx = y * width + x
        if !visited[idx] && isDark(idx) {
            visited[idx] = true
            isExteriorBg[idx] = true
            queue.append(idx)
        }
    }

    for x in 0..<width {
        enqueue(x, 0)
        enqueue(x, height - 1)
    }
    for y in 0..<height {
        enqueue(0, y)
        enqueue(width - 1, y)
    }

    var head = 0
    while head < queue.count {
        let curr = queue[head]
        head += 1
        let x = curr % width
        let y = curr / width
        if x > 0 { enqueue(x - 1, y) }
        if x + 1 < width { enqueue(x + 1, y) }
        if y > 0 { enqueue(x, y - 1) }
        if y + 1 < height { enqueue(x, y + 1) }
    }

    // Also catch deep interior black cutouts that are completely flat (< 8)
    // Wait: to keep chrome dark reflection bands glossy and solid, only punch holes where
    // a pixel is extremely dark AND near-zero local luminance (likely black backdrop gap inside horns/wings).
    for i in 0..<count {
        if isExteriorBg[i] {
            let o = i * 4
            buffer[o + 3] = 0
            buffer[o] = 0
            buffer[o + 1] = 0
            buffer[o + 2] = 0
        }
    }

    // Soften 1px fringe bordering exterior background using luminance alpha
    for y in 1..<(height - 1) {
        for x in 1..<(width - 1) {
            let idx = y * width + x
            if isExteriorBg[idx] { continue }
            let touchesBg = isExteriorBg[idx - 1] || isExteriorBg[idx + 1] || isExteriorBg[idx - width] || isExteriorBg[idx + width]
            if touchesBg {
                let o = idx * 4
                let luma = max(Int(buffer[o]), max(Int(buffer[o + 1]), Int(buffer[o + 2])))
                if luma < 44 {
                    let a = Double(luma) / 44.0
                    let alphaByte = UInt8(max(0, min(255, Int(a * 255.0))))
                    buffer[o + 3] = alphaByte
                }
            }
        }
    }

    // Compute tight bounding box of non-transparent pixels
    var minX = width, minY = height, maxX = 0, maxY = 0
    for y in 0..<height {
        for x in 0..<width {
            let idx = y * width + x
            if buffer[idx * 4 + 3] > 8 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
    }

    let bounds: CGRect
    if maxX > minX && maxY > minY {
        bounds = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    } else {
        bounds = CGRect(x: 0, y: 0, width: width, height: height)
    }

    let out = ctx.makeImage() ?? image
    return (out, bounds)
}

func savePNG(_ image: CGImage, to url: URL) throws {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "asset", code: 1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "asset", code: 2)
    }
}

try ensureFolderContents(URL(fileURLWithPath: catalogRoot))

var contactEntries: [(String, CGImage, String)] = []

for spec in specs {
    let srcURL = URL(fileURLWithPath: artifactDir).appendingPathComponent(spec.sourceName)
    guard let src = CGImageSourceCreateWithURL(srcURL as CFURL, nil),
          let rawImg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        print("MISSING: \(srcURL.path)")
        continue
    }

    let (alphaImg, tightBounds) = extractExteriorBlackAlpha(image: rawImg)

    // Pad tight bounding box slightly so thorns never clip
    let pad = max(tightBounds.width, tightBounds.height) * spec.cropMargin
    let cropRect = tightBounds.insetBy(dx: -pad, dy: -pad).intersection(
        CGRect(x: 0, y: 0, width: alphaImg.width, height: alphaImg.height)
    )
    let cropped = alphaImg.cropping(to: cropRect) ?? alphaImg

    // Downsample proportionally to maxDimension
    let scale = min(1.0, CGFloat(spec.maxDimension) / max(CGFloat(cropped.width), CGFloat(cropped.height)))
    let outW = max(1, Int((CGFloat(cropped.width) * scale).rounded()))
    let outH = max(1, Int((CGFloat(cropped.height) * scale).rounded()))

    let cs = CGColorSpaceCreateDeviceRGB()
    guard let outCtx = CGContext(
        data: nil, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { continue }
    outCtx.interpolationQuality = .high
    outCtx.draw(cropped, in: CGRect(x: 0, y: 0, width: outW, height: outH))
    guard let finalImg = outCtx.makeImage() else { continue }

    let folderURL = URL(fileURLWithPath: catalogRoot).appendingPathComponent(spec.destFolder)
    try ensureFolderContents(folderURL)
    let setURL = folderURL.appendingPathComponent("\(spec.destName).imageset")
    try fm.createDirectory(at: setURL, withIntermediateDirectories: true)

    let pngName = "\(spec.destName).png"
    let pngURL = setURL.appendingPathComponent(pngName)
    try savePNG(finalImg, to: pngURL)

    let contents: [String: Any] = [
        "images": [
            ["filename": pngName, "idiom": "universal"]
        ],
        "info": ["author": "xcode", "version": 1],
    ]
    try writeJSON(contents, to: setURL.appendingPathComponent("Contents.json"))

    let attrs = try fm.attributesOfItem(atPath: pngURL.path)
    let bytes = (attrs[.size] as? NSNumber)?.intValue ?? 0
    let kb = bytes / 1024
    let meta = "\(outW)x\(outH) px • \(kb) KB"
    print("OK \(spec.destFolder)/\(spec.destName): \(meta)")
    contactEntries.append((spec.destName, finalImg, meta))
}

// Generate Contact Sheet (4 x 2 grid on Obsidian #0A0A0C)
let cols = 4
let rows = max(1, (contactEntries.count + cols - 1) / cols)
let cellW = 520
let cellH = 440
let sheetW = cols * cellW + 40
let sheetH = rows * cellH + 100

let sheetCS = CGColorSpaceCreateDeviceRGB()
if let sc = CGContext(
    data: nil, width: sheetW, height: sheetH, bitsPerComponent: 8, bytesPerRow: 0,
    space: sheetCS, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) {
    sc.setFillColor(CGColor(red: 0.039, green: 0.039, blue: 0.047, alpha: 1))
    sc.fill(CGRect(x: 0, y: 0, width: sheetW, height: sheetH))

    let nsCtx = NSGraphicsContext(cgContext: sc, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx

    let titleAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 28, weight: .bold),
        .foregroundColor: NSColor(red: 0.90, green: 0.90, blue: 0.91, alpha: 1),
    ]
    NSString(string: "FontBat — Chrome Cybersigilism Artwork Contact Sheet").draw(
        at: NSPoint(x: 32, y: CGFloat(sheetH - 64)), withAttributes: titleAttrs
    )

    for (i, entry) in contactEntries.enumerated() {
        let col = i % cols
        let row = i / cols
        let x = 20 + col * cellW
        let y = sheetH - 90 - (row + 1) * cellH
        let card = CGRect(x: x + 12, y: y + 12, width: cellW - 24, height: cellH - 24)

        sc.setFillColor(CGColor(red: 0.08, green: 0.08, blue: 0.095, alpha: 1))
        sc.fill(card)
        sc.setStrokeColor(CGColor(red: 0.21, green: 0.21, blue: 0.24, alpha: 1))
        sc.setLineWidth(2)
        sc.stroke(card)

        let imgArea = CGRect(x: card.minX + 20, y: card.minY + 66, width: card.width - 40, height: card.height - 90)
        let img = entry.1
        let fit = min(imgArea.width / CGFloat(img.width), imgArea.height / CGFloat(img.height))
        let dw = CGFloat(img.width) * fit
        let dh = CGFloat(img.height) * fit
        let drawRect = CGRect(x: imgArea.midX - dw / 2, y: imgArea.midY - dh / 2, width: dw, height: dh)
        sc.draw(img, in: drawRect)

        let nameAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18, weight: .semibold),
            .foregroundColor: NSColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1),
        ]
        let metaAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .regular),
            .foregroundColor: NSColor(red: 0.58, green: 0.58, blue: 0.62, alpha: 1),
        ]
        NSString(string: entry.0).draw(at: NSPoint(x: card.minX + 20, y: card.minY + 34), withAttributes: nameAttrs)
        NSString(string: entry.2).draw(at: NSPoint(x: card.minX + 20, y: card.minY + 14), withAttributes: metaAttrs)
    }

    NSGraphicsContext.restoreGraphicsState()
    if let sheetImg = sc.makeImage() {
        try savePNG(sheetImg, to: URL(fileURLWithPath: contactSheetOut))
        print("CONTACT SHEET: \(contactSheetOut)")
    }
}
