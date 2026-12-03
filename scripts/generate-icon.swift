#!/usr/bin/env swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

func loadCGImage(at url: URL) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

func encodePNG(_ image: CGImage) -> Data? {
    let mutableData = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(mutableData, UTType.png.identifier as CFString, 1, nil) else {
        return nil
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return mutableData as Data
}

/// Crops a centered icon out of a light studio background and masks it onto a
/// standard 1024x1024 transparent macOS squircle canvas (824x824 icon grid).
func prepareTransparentSquirclePNG(from srcURL: URL, to dstURL: URL) throws {
    guard let img = loadCGImage(at: srcURL) else {
        fputs("Failed to load source image: \(srcURL.path)\n", stderr)
        exit(1)
    }

    let w = img.width
    let h = img.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    guard let probeCtx = CGContext(
        data: &pixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Failed to create probe context\n", stderr)
        exit(1)
    }
    probeCtx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))

    // Sample top-left corner pixel as the background reference (works for black or light backdrops).
    let bgR = Int(pixels[0])
    let bgG = Int(pixels[1])
    let bgB = Int(pixels[2])

    func isIconPixel(x: Int, y: Int) -> Bool {
        let idx = (y * w + x) * 4
        let r = Int(pixels[idx])
        let g = Int(pixels[idx + 1])
        let b = Int(pixels[idx + 2])
        let diff = abs(r - bgR) + abs(g - bgG) + abs(b - bgB)
        return diff > 45
    }

    let midY = h / 2
    let midX = w / 2
    var minX = 0
    while minX < w && !isIconPixel(x: minX, y: midY) { minX += 1 }
    var maxX = w - 1
    while maxX > 0 && !isIconPixel(x: maxX, y: midY) { maxX -= 1 }
    var minY = 0
    while minY < h && !isIconPixel(x: midX, y: minY) { minY += 1 }
    var maxY = h - 1
    while maxY > 0 && !isIconPixel(x: midX, y: maxY) { maxY -= 1 }

    let pad = 4
    let cropRect = CGRect(
        x: minX + pad,
        y: minY + pad,
        width: max(1, (maxX - minX) - pad * 2),
        height: max(1, (maxY - minY) - pad * 2)
    )

    guard let cropped = img.cropping(to: cropRect) else {
        fputs("Failed to crop source image\n", stderr)
        exit(1)
    }

    let outSize = 1024
    let iconSize: CGFloat = 824
    let inset = (CGFloat(outSize) - iconSize) / 2.0
    let iconRect = CGRect(x: inset, y: inset, width: iconSize, height: iconSize)

    guard let outCtx = CGContext(
        data: nil,
        width: outSize,
        height: outSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Failed to create output context\n", stderr)
        exit(1)
    }

    outCtx.interpolationQuality = .high
    outCtx.setAllowsAntialiasing(true)
    outCtx.setShouldAntialias(true)

    let cornerRadius: CGFloat = iconSize * 0.2237
    let clipPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    outCtx.saveGState()
    outCtx.addPath(clipPath)
    outCtx.clip()
    outCtx.draw(cropped, in: iconRect)
    outCtx.restoreGState()

    outCtx.addPath(clipPath)
    outCtx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.16])!)
    outCtx.setLineWidth(2.0)
    outCtx.strokePath()

    guard let finalImage = outCtx.makeImage(),
          let pngData = encodePNG(finalImage) else {
        fputs("Failed to encode PNG\n", stderr)
        exit(1)
    }

    try FileManager.default.createDirectory(at: dstURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try pngData.write(to: dstURL, options: .atomic)
}

func renderPNG(from sourceImage: CGImage?, size: Int) -> Data? {
    let s = CGFloat(size)
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        return nil
    }

    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    if let sourceImage {
        ctx.draw(sourceImage, in: CGRect(x: 0, y: 0, width: s, height: s))
    } else {
        // Fallback procedural icon if Assets/AppIcon.png is not present.
        func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
            CGColor(colorSpace: colorSpace, components: [r, g, b, a])!
        }
        let inset = s * 0.08
        let bgRect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
        let bgPath = CGPath(roundedRect: bgRect, cornerWidth: s * 0.20, cornerHeight: s * 0.20, transform: nil)
        ctx.saveGState()
        ctx.addPath(bgPath)
        ctx.clip()
        let colors = [rgba(0.11, 0.24, 0.54, 1.0), rgba(0.05, 0.11, 0.27, 1.0)] as CFArray
        if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(gradient, start: CGPoint(x: s / 2, y: bgRect.maxY), end: CGPoint(x: s / 2, y: bgRect.minY), options: [])
        }
        ctx.restoreGState()
    }

    guard let cgImage = ctx.makeImage() else { return nil }
    return encodePNG(cgImage)
}

func appendUInt32BE(_ value: UInt32, to data: inout Data) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

func buildICNS(from sourceImage: CGImage?, to outputURL: URL) throws {
    let icnsEntries: [(String, Int)] = [
        ("icp4", 16),
        ("icp5", 32),
        ("icp6", 64),
        ("ic07", 128),
        ("ic08", 256),
        ("ic09", 512),
        ("ic10", 1024),
        ("ic11", 32),
        ("ic12", 64),
        ("ic13", 256),
        ("ic14", 512)
    ]

    var pngCache: [Int: Data] = [:]
    var body = Data()

    for (osType, size) in icnsEntries {
        let pngData: Data
        if let cached = pngCache[size] {
            pngData = cached
        } else if let rendered = renderPNG(from: sourceImage, size: size) {
            pngCache[size] = rendered
            pngData = rendered
        } else {
            fputs("Failed to render \(size)px icon\n", stderr)
            exit(1)
        }

        body.append(contentsOf: osType.utf8)
        appendUInt32BE(UInt32(8 + pngData.count), to: &body)
        body.append(pngData)
    }

    var icnsData = Data()
    icnsData.append(contentsOf: "icns".utf8)
    appendUInt32BE(UInt32(8 + body.count), to: &icnsData)
    icnsData.append(body)

    try icnsData.write(to: outputURL, options: .atomic)
}

// MARK: - CLI Entrypoint

let args = CommandLine.arguments
if args.count == 4 && args[1] == "--prepare-png" {
    try prepareTransparentSquirclePNG(
        from: URL(fileURLWithPath: args[2]),
        to: URL(fileURLWithPath: args[3])
    )
    print("Prepared transparent squircle PNG at \(args[3])")
} else if args.count >= 2 {
    let outputICNS = URL(fileURLWithPath: args[1])
    let sourcePNGURL: URL? = args.count >= 3 ? URL(fileURLWithPath: args[2]) : nil
    let sourceImage = sourcePNGURL.flatMap { loadCGImage(at: $0) }
    try buildICNS(from: sourceImage, to: outputICNS)
} else {
    fputs("Usage:\n  generate-icon.swift <output.icns> [source.png]\n  generate-icon.swift --prepare-png <source.jpg> <output.png>\n", stderr)
    exit(1)
}
