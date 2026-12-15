import CoreGraphics
import Foundation
import ImageIO
import ShiroCore
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: ShiroIconGen <output.icns> <logo-512.png>\n", stderr)
    exit(1)
}

let icnsPath = args[1]
let logoPngPath = args[2]

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

func renderPNGData(pixels: Int) -> Data {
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
        fputs("Failed to create PNG destination\n", stderr)
        exit(1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        fputs("Failed to finalize PNG\n", stderr)
        exit(1)
    }
    return data as Data
}

// Render each unique pixel size once
var pngBySize: [Int: Data] = [:]
for px in [16, 32, 64, 128, 256, 512, 1024] {
    pngBySize[px] = renderPNGData(pixels: px)
}

// Pack native Apple ICNS container directly (standard PNG-based OSTypes)
let icnsEntries: [(fourCC: String, pixels: Int)] = [
    ("icp4", 16),   // 16x16
    ("ic11", 32),   // 16x16@2x
    ("icp5", 32),   // 32x32
    ("ic12", 64),   // 32x32@2x
    ("ic07", 128),  // 128x128
    ("ic13", 256),  // 128x128@2x
    ("ic08", 256),  // 256x256
    ("ic14", 512),  // 256x256@2x
    ("ic09", 512),  // 512x512
    ("ic10", 1024)  // 512x512@2x
]

var chunks = Data()
for entry in icnsEntries {
    guard let png = pngBySize[entry.pixels] else { continue }
    let typeBytes = Array(entry.fourCC.utf8)
    chunks.append(contentsOf: typeBytes)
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
