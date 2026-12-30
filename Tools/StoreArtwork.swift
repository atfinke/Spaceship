// Compose three storefront cards from unretouched simulator screenshots.
// xcrun swift Tools/StoreArtwork.swift Captures Artwork
import AppKit
import ImageIO

private func stop(_ reason: String) -> Never {
    FileHandle.standardError.write(Data((reason + "\n").utf8))
    exit(1)
}

let args = CommandLine.arguments
guard args.count == 3 else { stop("Expected a folder of gameplay PNGs and a separate output folder.") }
let input = URL(fileURLWithPath: args[1], isDirectory: true).standardizedFileURL.resolvingSymlinksInPath()
let output = URL(fileURLWithPath: args[2], isDirectory: true).standardizedFileURL.resolvingSymlinksInPath()
guard output != input else { stop("Keep the source captures separate.") }
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

struct Card {
    let file: String
    let title: String
    let accent: String
    let bright: Int
    let tint: Int
}

let cards = [
    Card(file: "01-blast", title: "Blast every", accent: "asteroid", bright: 0x7cf4ff, tint: 0x0955bc),
    Card(file: "02-save", title: "Double points", accent: "for close saves", bright: 0xffcf5b, tint: 0xc13768),
    Card(file: "03-best", title: "Beat your", accent: "best", bright: 0xcab0ff, tint: 0x6531cf)
]

func gradient(_ colors: [NSColor]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors.map { $0.cgColor } as CFArray, locations: nil)!
}

func headline(_ words: String, y: CGFloat, size: CGFloat, tint: Int, width: CGFloat) {
    let system = NSFont.systemFont(ofSize: size, weight: .heavy)
    let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? system
    let text = NSAttributedString(string: words, attributes: [
        .foregroundColor: color(tint), .font: font, .kern: -size * 0.027
    ])
    let measure = text.size()
    guard measure.width < 0.94 * width else { stop("Headline does not fit the artwork.") }
    text.draw(at: CGPoint(x: (width - measure.width) / 2, y: y - measure.height / 2))
}

func render(_ card: Card) {
    let name = card.file + ".png"
    guard let png = CGImageSourceCreateWithURL(input.appendingPathComponent(name) as CFURL, nil),
          let screen = CGImageSourceCreateImageAtIndex(png, 0, nil),
          screen.height > screen.width else { stop("Expected portrait capture \(name)") }
    let ratio = CGFloat(screen.width) / CGFloat(screen.height)
    let pad = ratio > 0.6
    let (w, h) = pad ? (2064, 2752) : (1320, 2868)
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                        bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let unit = CGFloat(w) / 1000
    let height = CGFloat(h) / unit
    let bounds = CGRect(x: 0, y: 0, width: 1000, height: height)
    ctx.scaleBy(x: unit, y: unit)
    ctx.setFillColor(color(0x090920).cgColor)
    ctx.fill(bounds)
    let closeup = card.file == "01-blast"
    if closeup {
        // Bring the ship and the cracks into view at thumbnail size.
        let zoom: CGFloat = pad ? 1.6 : 1.26
        let width = 1000 * zoom
        let crop = CGRect(x: pad ? -525 : -156, y: -height * 0.069,
                          width: width, height: width / ratio)
        ctx.interpolationQuality = .high
        ctx.draw(screen, in: crop)
        let fade = gradient([color(0x090920, 0), color(0x090920)])
        ctx.drawLinearGradient(fade, start: CGPoint(x: 0, y: height * 0.7),
                               end: CGPoint(x: 0, y: height * 0.809), options: [.drawsAfterEndLocation])
    } else {
        for p in [CGPoint(x: 60, y: height * 0.57), CGPoint(x: 940, y: height * 0.15)] {
            let glow = gradient([color(card.tint, 0.87), color(card.tint, 0)])
            ctx.drawRadialGradient(glow, startCenter: p, startRadius: 0, endCenter: p, endRadius: 900, options: [])
        }
        var seed: UInt64 = 77
        func next() -> CGFloat {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1
            return CGFloat(seed >> 40) / 16_777_216
        }
        for _ in 0..<440 {
            let x = next() * 1000, y = next() * height, s = 1.2 + 3 * next()
            if y > height * 0.79 && x > 85 && x < 915 { continue }
            ctx.setFillColor(color(0xd6eaff, 0.16 + 0.55 * next()).cgColor)
            ctx.fill(CGRect(x: x, y: y, width: s, height: s))
        }
        for (x, y) in [(CGFloat(83), CGFloat(0.83)), (912, 0.925), (966, 0.52), (48, 0.16)] {
            ctx.setFillColor(color(card.bright).cgColor)
            ctx.fill(CGRect(x: x - 3, y: height * y - 15, width: 6, height: 30))
            ctx.fill(CGRect(x: x - 12, y: height * y - 3, width: 24, height: 6))
        }
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    let titleSize: CGFloat = pad ? 75 : 100
    headline(card.title, y: height * 0.932, size: titleSize, tint: 0xffffff, width: 1000)
    headline(card.accent, y: height * 0.932 - titleSize * 1.04,
             size: titleSize, tint: card.bright, width: 1000)
    NSGraphicsContext.restoreGraphicsState()

    if !closeup {
        let deviceHeight = height * (pad ? 0.745 : 0.766)
        let frame = CGRect(x: (1000 - deviceHeight * ratio) / 2, y: height * 0.037,
                           width: deviceHeight * ratio, height: deviceHeight)
        let edge: CGFloat = pad ? 19 : 15
        let radius: CGFloat = pad ? 21 : 90
        let shell = frame.insetBy(dx: -edge, dy: -edge)
        func rounded(_ r: CGRect, _ corner: CGFloat) -> CGPath {
            CGPath(roundedRect: r, cornerWidth: corner, cornerHeight: corner, transform: nil)
        }
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 48, color: color(0x010111, 0.85).cgColor)
        ctx.setFillColor(color(0x03030b).cgColor)
        ctx.addPath(rounded(shell, radius + edge))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.addPath(rounded(shell, radius + edge))
        ctx.clip()
        let metal = gradient([color(card.bright), color(0x545973), color(0x151429), color(0xb2b7cf)])
        ctx.drawLinearGradient(metal, start: shell.origin, end: CGPoint(x: shell.maxX, y: shell.maxY), options: [])
        ctx.setFillColor(color(0x04040a).cgColor)
        ctx.addPath(rounded(shell.insetBy(dx: 4, dy: 4), radius + edge - 4))
        ctx.fillPath()
        ctx.addPath(rounded(frame, radius))
        ctx.clip()
        ctx.interpolationQuality = .high
        ctx.draw(screen, in: frame)
        if !pad {
            ctx.setFillColor(color(0x000000).cgColor)
            ctx.addPath(rounded(CGRect(x: 378, y: frame.maxY - 99, width: 244, height: 73), 37))
            ctx.fillPath()
        }
    }
    let destination = output.appendingPathComponent(name)
    guard let writer = CGImageDestinationCreateWithURL(destination as CFURL, "public.png" as CFString, 1, nil),
          let image = ctx.makeImage() else { stop("Could not prepare \(name)") }
    CGImageDestinationAddImage(writer, image, nil)
    guard CGImageDestinationFinalize(writer) else { stop("Could not export \(name)") }
    print("\(name)  \(w) × \(h)")
}

cards.forEach(render)
