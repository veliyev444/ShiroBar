import CoreGraphics
import CoreText
import Foundation
import ImageIO
import ShiroCore
import UniformTypeIdentifiers

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

func writePNG(image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fputs("Failed to create PNG destination at \(path)\n", stderr)
        exit(1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        fputs("Failed to finalize PNG at \(path)\n", stderr)
        exit(1)
    }
}

func renderIconPNGData(pixels: Int) -> Data {
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Failed to create CGContext for \(pixels)px\n", stderr)
        exit(1)
    }

    ctx.clear(CGRect(x: 0, y: 0, width: pixels, height: pixels))
    ShiroPortraitDrawing.drawAppIcon(in: ctx, size: CGFloat(pixels), includeCard: true)

    guard let image = ctx.makeImage() else {
        fputs("Failed to snapshot CGImage for \(pixels)px\n", stderr)
        exit(1)
    }

    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data as CFMutableData, UTType.png.identifier as CFString, 1, nil) else {
        fputs("Failed to create PNG data destination\n", stderr)
        exit(1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        fputs("Failed to finalize PNG data\n", stderr)
        exit(1)
    }
    return data as Data
}

func drawText(
    _ text: String,
    at point: CGPoint,
    size: CGFloat,
    weight: CGFloat,
    color: CGColor,
    in ctx: CGContext
) {
    let font = CTFontCreateWithName("HelveticaNeue" as CFString, size, nil)
    let boldFont = weight >= 0.4 ? CTFontCreateWithName("HelveticaNeue-Bold" as CFString, size, nil)
        : (weight >= 0.15 ? CTFontCreateWithName("HelveticaNeue-Medium" as CFString, size, nil) : font)

    let attrs: [CFString: Any] = [
        kCTFontAttributeName: boldFont,
        kCTForegroundColorAttributeName: color
    ]
    let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)

    ctx.saveGState()
    ctx.textMatrix = .identity
    ctx.textPosition = point
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func measureTextWidth(_ text: String, size: CGFloat, weight: CGFloat) -> CGFloat {
    let name: CFString = weight >= 0.4 ? "HelveticaNeue-Bold" as CFString
        : (weight >= 0.15 ? "HelveticaNeue-Medium" as CFString : "HelveticaNeue" as CFString)
    let font = CTFontCreateWithName(name, size, nil)
    let attrs: [CFString: Any] = [kCTFontAttributeName: font]
    let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}

func buildShowcaseScreenshot(outputPath: String) {
    let W = 1440
    let H = 860
    guard let ctx = CGContext(
        data: nil,
        width: W,
        height: H,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Failed to allocate screenshot context\n", stderr)
        exit(1)
    }

    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    // 1. Sleek Dark Twilight Background
    let bgColors = [
        CGColor(red: 0.055, green: 0.060, blue: 0.095, alpha: 1.0),
        CGColor(red: 0.095, green: 0.088, blue: 0.145, alpha: 1.0),
        CGColor(red: 0.055, green: 0.058, blue: 0.090, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.45, 1.0]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: CGFloat(H)), end: CGPoint(x: CGFloat(W), y: 0), options: [])
    }

    // Soft pastel sakura glow behind top header
    let halo = [
        CGColor(red: 0.97, green: 0.66, blue: 0.77, alpha: 0.14),
        CGColor(red: 0.62, green: 0.54, blue: 0.96, alpha: 0.05),
        CGColor(red: 0, green: 0, blue: 0, alpha: 0)
    ] as CFArray
    if let radial = CGGradient(colorsSpace: colorSpace, colors: halo, locations: [0, 0.5, 1]) {
        ctx.drawRadialGradient(radial, startCenter: CGPoint(x: 360, y: 745), startRadius: 10, endCenter: CGPoint(x: 360, y: 745), endRadius: 420, options: [])
    }

    // 2. Header (Logo + Title + Subtitle + Pill Badge)
    let marginX: CGFloat = 76
    let headerY: CGFloat = 716

    ctx.saveGState()
    ctx.translateBy(x: marginX, y: headerY)
    ShiroPortraitDrawing.drawAppIcon(in: ctx, size: 88, includeCard: true)
    ctx.restoreGState()

    drawText(
        "ShiroBar",
        at: CGPoint(x: marginX + 108, y: headerY + 42),
        size: 40,
        weight: 0.6,
        color: CGColor(red: 0.97, green: 0.98, blue: 1.0, alpha: 1.0),
        in: ctx
    )
    drawText(
        "Open-source chibi anime companion living on your MacBook Pro Touch Bar",
        at: CGPoint(x: marginX + 108, y: headerY + 13),
        size: 18,
        weight: 0.0,
        color: CGColor(red: 0.67, green: 0.70, blue: 0.80, alpha: 1.0),
        in: ctx
    )

    // Top-right badge pill
    let badgeText = "macOS 13+  ·  Universal  ·  MIT"
    let badgeW = measureTextWidth(badgeText, size: 14, weight: 0.2) + 32
    let badgeRect = CGRect(x: CGFloat(W) - marginX - badgeW, y: headerY + 32, width: badgeW, height: 34)
    let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: 17, cornerHeight: 17, transform: nil)
    ctx.setFillColor(CGColor(red: 0.14, green: 0.15, blue: 0.22, alpha: 0.95))
    ctx.addPath(badgePath)
    ctx.fillPath()
    ctx.setStrokeColor(CGColor(red: 0.97, green: 0.66, blue: 0.77, alpha: 0.40))
    ctx.setLineWidth(1.2)
    ctx.addPath(badgePath)
    ctx.strokePath()
    drawText(
        badgeText,
        at: CGPoint(x: badgeRect.minX + 16, y: badgeRect.minY + 11),
        size: 14,
        weight: 0.2,
        color: CGColor(red: 0.97, green: 0.78, blue: 0.86, alpha: 1.0),
        in: ctx
    )

    // 3. Prepare 4 Authentic Live Rendered Touch Bar Scenes
    let stageW: Double = 460.0

    // Scene 1: Cozy Room — Lounging on the sofa + music note + Taiyaki treat
    let sim1 = ShiroSimulation(theme: .cozyRoom, stageWidth: stageW, seed: 101)
    sim1.sendToSofa(activity: .lounge)
    for _ in 0..<240 { sim1.tick(dt: 1.0 / 60.0) }
    // Ensure a cute music note is floating right above her & drop a snack nicely far away without waking lounging
    let sim1Gaming = ShiroSimulation(theme: .cozyRoom, stageWidth: stageW, seed: 104)
    sim1Gaming.sendToSofa(activity: .lounge)
    for _ in 0..<320 { sim1Gaming.tick(dt: 1.0 / 60.0) }

    // Scene 2: Sakura Night — Happy headpats (hearts & blush) + drifting sakura petals
    let sim2 = ShiroSimulation(theme: .sakuraNight, stageWidth: stageW, seed: 202)
    for _ in 0..<90 { sim2.tick(dt: 1.0 / 60.0) }
    sim2.petShiro(gentleReconcile: true)
    for _ in 0..<18 { sim2.tick(dt: 1.0 / 60.0) }

    // Scene 3: Rainy Tokyo — Angry (💢) + Yarn ball + Dango snack
    let sim3 = ShiroSimulation(theme: .tokyoRain, stageWidth: stageW, seed: 303)
    for _ in 0..<50 { sim3.tick(dt: 1.0 / 60.0) }
    sim3.dropSnack(at: 330.0, kind: .dango)
    sim3.throwYarnBall()
    for _ in 0..<28 { sim3.tick(dt: 1.0 / 60.0) }
    sim3.triggerAngry(reasonSleepInterrupt: false)
    for _ in 0..<10 { sim3.tick(dt: 1.0 / 60.0) }

    // Scene 4: Pure Black (Minimal OLED) — Chasing pink firefly pointer!
    let sim4 = ShiroSimulation(theme: .minimalOLED, stageWidth: stageW, seed: 404)
    sim4.handlePointerMove(to: 355.0)
    for _ in 0..<45 { sim4.tick(dt: 1.0 / 60.0) }

    let scenes: [(title: String, caption: String, sim: ShiroSimulation)] = [
        ("Cozy Room (Sofa)", "Lounges on the sofa, plays her mini handheld console, or naps under a blanket", sim1Gaming),
        ("Sakura Night", "Tap or stroke to headpat — happy blush & hearts under drifting sakura petals", sim2),
        ("Rainy Tokyo (Lo-fi)", "Poke 3x to make her grumpy — cheer her up with Japanese snacks or a yarn ball", sim3),
        ("Pure Black (Minimal OLED)", "Distraction-free OLED black — drag your finger along the Touch Bar to play", sim4)
    ]

    let bezelW: CGFloat = CGFloat(W) - marginX * 2
    let bezelH: CGFloat = 92
    let rowSpacing: CGFloat = 152
    let firstRowY: CGFloat = 556

    for (idx, item) in scenes.enumerated() {
        let y = firstRowY - CGFloat(idx) * rowSpacing

        // Row label + caption
        drawText(
            item.title,
            at: CGPoint(x: marginX + 4, y: y + bezelH + 13),
            size: 16,
            weight: 0.45,
            color: CGColor(red: 0.94, green: 0.95, blue: 0.99, alpha: 1.0),
            in: ctx
        )
        let titleW = measureTextWidth(item.title, size: 16, weight: 0.45)
        drawText(
            "  ·  \(item.caption)",
            at: CGPoint(x: marginX + 4 + titleW, y: y + bezelH + 13),
            size: 14,
            weight: 0.0,
            color: CGColor(red: 0.56, green: 0.60, blue: 0.72, alpha: 1.0),
            in: ctx
        )

        // Realistic MacBook Pro Glossy Touch Bar Hardware Housing
        let outerRect = CGRect(x: marginX, y: y, width: bezelW, height: bezelH)
        let outerPath = CGPath(roundedRect: outerRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
        ctx.setFillColor(CGColor(red: 0.02, green: 0.02, blue: 0.03, alpha: 1.0))
        ctx.addPath(outerPath)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.setStrokeColor(CGColor(red: 0.25, green: 0.26, blue: 0.35, alpha: 0.85))
        ctx.setLineWidth(1.5)
        ctx.addPath(outerPath)
        ctx.strokePath()

        // Left "X" / esc pill
        let escRect = CGRect(x: marginX + 14, y: y + 14, width: 54, height: bezelH - 28)
        let escPath = CGPath(roundedRect: escRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.21, alpha: 1.0))
        ctx.addPath(escPath)
        ctx.fillPath()
        drawText(
            "esc",
            at: CGPoint(x: escRect.minX + 14, y: escRect.minY + 25),
            size: 16,
            weight: 0.15,
            color: CGColor(red: 0.78, green: 0.80, blue: 0.86, alpha: 1.0),
            in: ctx
        )

        // Right mini Control Strip hint (Shiro tray icon + brightness/volume pills)
        let stripW: CGFloat = 116
        let stripX = marginX + bezelW - 14 - stripW
        let stripRect = CGRect(x: stripX, y: y + 14, width: stripW, height: bezelH - 28)
        let stripPath = CGPath(roundedRect: stripRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setFillColor(CGColor(red: 0.12, green: 0.13, blue: 0.17, alpha: 1.0))
        ctx.addPath(stripPath)
        ctx.fillPath()

        // Draw mini Shiro Control Strip icon inside right strip
        ctx.saveGState()
        ctx.translateBy(x: stripX + 14, y: y + 25)
        ShiroPortraitDrawing.drawAppIcon(in: ctx, size: 42, includeCard: false)
        ctx.restoreGState()

        // Minimal volume / brightness dots inside Control Strip
        ctx.setFillColor(CGColor(red: 0.62, green: 0.65, blue: 0.74, alpha: 0.65))
        ctx.fillEllipse(in: CGRect(x: stripX + 68, y: y + 40, width: 12, height: 12))
        ctx.fillEllipse(in: CGRect(x: stripX + 90, y: y + 40, width: 12, height: 12))

        // Main OLED Touch Bar Canvas (real ShiroTouchBarDrawing scaled crisply!)
        let canvasX = escRect.maxX + 14
        let canvasW = stripX - 14 - canvasX
        let canvasH: CGFloat = bezelH - 20
        let canvasRect = CGRect(x: canvasX, y: y + 10, width: canvasW, height: canvasH)
        let canvasClip = CGPath(roundedRect: canvasRect, cornerWidth: 8, cornerHeight: 8, transform: nil)

        ctx.saveGState()
        ctx.addPath(canvasClip)
        ctx.clip()
        ctx.translateBy(x: canvasRect.minX, y: canvasRect.minY)
        let scaleX = canvasRect.width / CGFloat(stageW)
        let scaleY = canvasRect.height / 30.0
        ctx.scaleBy(x: scaleX, y: scaleY)
        ShiroTouchBarDrawing.draw(simulation: item.sim, in: ctx, bounds: CGRect(x: 0, y: 0, width: stageW, height: 30.0))
        ctx.restoreGState()
    }

    // 4. Subtle Footer
    let footer = "shirobar-app.web.app   ·   github.com/veliyev444/ShiroBar"
    let footerW = measureTextWidth(footer, size: 14, weight: 0.1)
    drawText(
        footer,
        at: CGPoint(x: (CGFloat(W) - footerW) * 0.5, y: 28),
        size: 14,
        weight: 0.1,
        color: CGColor(red: 0.50, green: 0.54, blue: 0.66, alpha: 0.9),
        in: ctx
    )

    guard let snapshot = ctx.makeImage() else {
        fputs("Failed to snapshot showcase image\n", stderr)
        exit(1)
    }
    writePNG(image: snapshot, to: outputPath)
    print("Generated showcase screenshot (\(W)x\(H)) at \(outputPath)")
}

// MARK: - CLI Entrypoint

let args = CommandLine.arguments
if args.count >= 3 && args[1] == "--screenshot" {
    buildShowcaseScreenshot(outputPath: args[2])
    exit(0)
}

guard args.count >= 3 else {
    fputs("Usage:\n  ShiroIconGen <output.icns> <logo-512.png>\n  ShiroIconGen --screenshot <output.png>\n", stderr)
    exit(1)
}

let icnsPath = args[1]
let logoPngPath = args[2]

var pngBySize: [Int: Data] = [:]
for px in [16, 32, 64, 128, 256, 512, 1024] {
    pngBySize[px] = renderIconPNGData(pixels: px)
}

let icnsEntries: [(fourCC: String, pixels: Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var chunks = Data()
for entry in icnsEntries {
    guard let png = pngBySize[entry.pixels] else { continue }
    chunks.append(contentsOf: Array(entry.fourCC.utf8))
    var chunkLen = UInt32(8 + png.count).bigEndian
    withUnsafeBytes(of: &chunkLen) { chunks.append(contentsOf: $0) }
    chunks.append(png)
}

var icnsData = Data()
icnsData.append(contentsOf: Array("icns".utf8))
var totalLen = UInt32(8 + chunks.count).bigEndian
withUnsafeBytes(of: &totalLen) { icnsData.append(contentsOf: $0) }
icnsData.append(chunks)

try icnsData.write(to: URL(fileURLWithPath: icnsPath))
if let logo512 = pngBySize[512] {
    try logo512.write(to: URL(fileURLWithPath: logoPngPath))
}

print("Generated native ICNS (\(icnsData.count) bytes) at \(icnsPath)")
