import SpriteKit
import UIKit

/// An orbital night, painted once on a low-resolution grid. Only the
/// compositing layers move, so dust and dither stay in place on each retry.
@MainActor
final class OrbitSky: SKNode {
    // Preserve square stars as the window widens. Each grid is drawn lazily
    // and retained across retries and device rotations.
    private static let night = nightSky(width: 224, height: 448)
    private static let portrait = nightSky(width: 288, height: 384)
    private static let landscape = nightSky(width: 448, height: 336)
    private static let moon = paint(112, 72, planet)
    private static let spark = paint(17, 17, star)
    private static let world = paint(256, 224, surface)
    private static let warning = paint(256, 224, alarm)

    private let field: SKSpriteNode
    private let satellite = SKSpriteNode(texture: OrbitSky.moon)
    private let alert = SKSpriteNode(texture: OrbitSky.warning)
    private let stars = SKNode()
    private let size: CGSize
    private let moonX: CGFloat
    private var lastWave = 0

    init(size: CGSize, horizonY: CGFloat) {
        self.size = size
        let ratio = size.width / size.height
        let texture = ratio > 1 ? Self.landscape : (ratio > 0.61 ? Self.portrait : Self.night)
        field = SKSpriteNode(texture: texture)
        let scale = min(size.height / 520, size.width / 260)
        // The outer rings span 47 pixels on either side of the center.
        moonX = max(size.width * 0.19, 47 * scale + 12)
        super.init()
        zPosition = -100

        field.size = CGSize(width: size.width + 10, height: size.height + 10)
        field.position = CGPoint(x: size.width / 2, y: size.height / 2)
        field.blendMode = .replace
        addChild(field)

        satellite.size = CGSize(width: 112 * scale, height: 72 * scale)
        satellite.position = CGPoint(x: moonX, y: size.height * 0.823)
        satellite.zPosition = 1
        addChild(satellite)

        // Slowly breathing four-point stars above the dust.
        stars.zPosition = 2
        let points: [(CGFloat, CGFloat, CGFloat)] = [
            (0.38, 0.905, 9), (0.86, 0.816, 12), (0.96, 0.627, 8),
            (0.135, 0.574, 11), (0.56, 0.525, 7), (0.735, 0.418, 10),
            (0.052, 0.314, 8), (0.345, 0.29, 7), (0.922, 0.263, 8)
        ]
        for (x, y, radius) in points {
            let glint = SKSpriteNode(texture: Self.spark)
            glint.position = CGPoint(x: x * size.width, y: y * size.height)
            glint.size = CGSize(width: radius * 2, height: radius * 2)
            glint.blendMode = .add
            glint.alpha = 0.32
            stars.addChild(glint)
        }
        addChild(stars)

        let earth = SKSpriteNode(texture: Self.world)
        earth.size = CGSize(width: size.width + 4, height: max(316, horizonY * 2 + 4))
        earth.position = CGPoint(x: size.width / 2, y: horizonY - earth.size.height / 448)
        earth.zPosition = 3
        addChild(earth)
        alert.position = earth.position
        alert.size = earth.size
        alert.zPosition = 4
        alert.alpha = 0
        addChild(alert)
    }

    required init?(coder: NSCoder) { return nil }

    /// The fatal edge follows the center of each physical pixel of the rim.
    func surfaceY(at x: CGFloat) -> CGFloat {
        let column = Int(floor((x + 2) * 256 / alert.size.width))
        let dip = Self.limb(column, 112)
        return alert.position.y + (0.5 - dip) * alert.size.height / 224
    }

    func update(time: TimeInterval, shipX: CGFloat, danger: CGFloat, wave: Int) {
        let still = UIAccessibility.isReduceMotionEnabled
        let offset = still ? 0 : 0.5 - shipX / size.width
        let t = still ? 0 : time
        field.position.x = size.width / 2 + offset * 3
        satellite.position.x = moonX + offset * 6
        satellite.position.y = size.height * 0.823 + 1.5 * sin(t * 0.19)
        stars.position = CGPoint(x: offset * 12, y: 3 * sin(t * 0.33))
        for (i, glint) in stars.children.enumerated() {
            let pulse = sin(t * (0.93 + 0.073 * Double(i)) + Double(i) * 4)
            glint.alpha = 0.32 + 0.19 * pulse
        }
        alert.alpha = min(1, max(0, danger)) * (0.9 + 0.1 * sin(t * 10))

        if wave != lastWave {
            lastWave = wave
            // Drift through violet, aurora and rose, then return to deep blue.
            let hues: [SKColor] = [.black,
                SKColor(red: 0.19, green: 0.04, blue: 0.3, alpha: 1),
                SKColor(red: 0.02, green: 0.21, blue: 0.27, alpha: 1),
                SKColor(red: 0.28, green: 0.04, blue: 0.17, alpha: 1)]
            let index = (max(1, wave) - 1) % hues.count
            field.run(.colorize(with: hues[index], colorBlendFactor: index == 0 ? 0 : 0.26,
                                duration: wave <= 1 ? 0 : 1.5), withKey: "orbit")
        }
    }
}

// MARK: - Pixel atlas

private extension OrbitSky {
    typealias RGB = SIMD3<Double>
    typealias Pixel = (RGB, Double)

    // Immutable, tileable noise for clouds, surface lights and dust.
    static let grain: [Double] = {
        var seed: UInt64 = 20140102
        return (0..<16384).map { _ in
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 40) / 16_777_216
        }
    }()

    static func speck(_ x: Int, _ y: Int) -> Double {
        grain[(y & 127) * 128 + (x & 127)]
    }

    static func cloud(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y))
        let fx = x - Double(ix), fy = y - Double(iy)
        let u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy)
        let a = speck(ix, iy) * (1 - u) + speck(ix + 1, iy) * u
        let b = speck(ix, iy + 1) * (1 - u) + speck(ix + 1, iy + 1) * u
        return a * (1 - v) + b * v
    }

    static func nightSky(width: Int, height: Int) -> SKTexture {
        paint(width, height) { x, y in
            sky(x, y, u: Double(x) / Double(width), v: Double(y) / Double(height))
        }
    }

    static func sky(_ x: Int, _ y: Int, u: Double, v: Double) -> Pixel {
        let grit = speck(x + y / 64 * 31, y + x / 64 * 7)
        let span = v - 0.3 - u * 0.5 - 0.046 * sin(u * 5.8)
        let warp = cloud(u * 3, v * 7) - 0.5
        let a = cloud(u * 8, span * 20 + warp * 3)
        let b = cloud(u * 22, span * 68 + a * 4)
        let c = cloud(u * 55, span * 171)
        let dust = 0.55 * a + 0.3 * b + 0.15 * c
        let ribbon = span + warp * 0.15 + (dust - 0.5) * 0.18
        let width = max(0, 1 - abs(ribbon) * 5.3)
        let bright = max(0, 1 - abs(ribbon - 0.032) * 14)
        let wisp = width * (dust * 0.75 + bright * (0.15 + b * 0.42))
        let intensity = floor((wisp * 8) + grit * 0.7) / 8
        let veil = 0.44 + 0.56 * abs(2 * u - 1)
        let violet = RGB(42, 22, 90) + RGB(31, -8, -7) * u
        var color = RGB(6, 10, 30) + RGB(6, 2, 11) * v
        color += RGB(0, 18, 46) * (max(0, 1 - abs(v - 0.2) * 5.4) * (1 - u * 0.64))
        color += RGB(7, 15, 33) * (dust * dust)
        color += violet * (intensity * veil)
        color += RGB(repeating: (grit - 0.5) * 3)
        // The smaller, distant stars stay fixed within the dust.
        if grit > 0.9967 {
            let tint = speck(x + 40, y)
            let light = RGB(97, 143, 211) + RGB(78, -23, -62) * tint
            color += light * (0.13 + 0.59 * tint * tint)
        }
        return (color, 1)
    }

    static func planet(_ x: Int, _ y: Int) -> Pixel {
        // The back of the rings, the lit sphere and the near arc share
        // a three-quarter key from the upper left.
        let dx = Double(x) - 55.5, dy = Double(y) - 35.5
        let px = (0.94 * dx + 0.342 * dy) / 21
        let py = (0.94 * dy - 0.342 * dx) / 21
        let radius = sqrt(px * px + py * py)
        let ring = sqrt(px * px + 25 * py * py)
        let grit = speck(x, y)
        if ring > 1.35, ring < 2.36, radius > 1 || py < 0 {
            let lit = px < -0.4 ? 1.0 : 0.54
            let density = ring < 1.82 ? 0.7 : (ring < 1.96 ? 0.08 : 0.42)
            return (RGB(191, 145, 243), density * lit * (0.73 + grit * 0.27))
        }
        if radius > 1 {
            let halo = max(0, 1 - (radius - 1) * 1.45)
            return (RGB(110, 81, 203), halo * halo * 0.21)
        }

        let depth = sqrt(max(0, 1 - radius * radius))
        let light = max(0, -px * 0.4 + py * 0.8 - depth * 0.36)
        let latitude = py + 0.1 * depth + 0.08 * cloud(px * 3, py * 18)
        let bands = cloud(px * 1.4, latitude * 12)
        let shade = floor(light * (6 + bands * 4) + grit) / 8
        var color = RGB(21, 20, 57) + RGB(16, 8, 30) * bands
        color += RGB(126, 84, 155) * shade
        if radius > 0.95 {
            color += RGB(52, 43, 60) * (0.22 + light)
        }
        return (color, 1)
    }

    static func star(_ x: Int, _ y: Int) -> Pixel {
        let dx = Double(x - 8), dy = Double(y - 8)
        let r = sqrt(dx * dx + dy * dy)
        let ray = (dx == 0 || dy == 0) ? max(0, 1 - r / 4) : 0
        let glow = max(0, 1 - r / 8)
        return (RGB(167, 210, 255), min(1, ray + 0.27 * glow * glow))
    }

    /// Positive distances are above the atmosphere. Keep the dip at either
    /// edge very shallow so the full-width defense line is easy to read.
    static func limb(_ x: Int, _ y: Int) -> Double {
        let u = (Double(x) + 0.5) / 128 - 1
        return Double(y - 112) + (4 * u * u).rounded()
    }

    static func surface(_ x: Int, _ y: Int) -> Pixel {
        let height = limb(x, y)
        let column = Double(x)
        let sunrise = max(0, 1 - abs(column - 48) * 0.019)
        let dawn = sunrise * sunrise
        if height == 0 {
            return (RGB(110, 248, 252) + RGB(144, 0, -66) * dawn, 1)
        }
        if height > 0 {
            let glow = 0.62 * exp(-height / 4) + 0.28 * exp(-height / 22)
            return (RGB(10, 130, 211) + RGB(137, -20, -45) * dawn, glow)
        }
        let depth = -height
        let haze = exp(-depth / 13)
        let grit = speck(x, y)
        let a = cloud(column * 0.034, depth * 0.28)
        let b = cloud(column * 0.079, depth * 0.67)
        let relief = floor(6 * (0.65 * a + 0.35 * b) + grit * 0.6) / 6
        var color = RGB(4, 8, 24) + RGB(13, 42, 84) * haze
        color += RGB(23, 132, 141) * (relief * haze)
        color += RGB(23, 80, 113) * exp(-depth / 3)
        color += RGB(127, 60, 10) * (dawn * exp(-depth / 7))
        // A second arc of light catches the sea beyond the coastline. Keep
        // settlements close to the limb so the steering hint stays readable.
        guard depth < 28 else { return (color, 1) }
        let u = (column - 128) / 128
        let arc = depth - (12 + 5 * u * u)
        let band = max(0, 1 - abs(arc) * 0.072)
        let coast = arc - (cloud(column * 0.04, 2.8) - 0.5) * 10 - (b - 0.5) * 2
        let reflection = coast > 0 ? 0.29 : 0.69 + 0.6 * relief
        color += RGB(9, 43, 81) * (band * band * reflection)
        let cluster = cloud(column * 0.082, 3)
        if abs(coast) < 2, cluster > 0.46, grit > 0.58 {
            let light = min(0.95, (grit - 0.44) * 1.9) * (1 - depth / 30)
            color += RGB(255, 139, 46) * (light * (0.7 + cluster))
        } else if depth > 5, relief > 0.54, grit > 0.86, abs(a - 0.62) < 0.13 {
            let light = (grit - 0.81) * 4 * (1 - depth / 29)
            color += RGB(255, 166, 87) * light
        }
        return (color, 1)
    }

    static func alarm(_ x: Int, _ y: Int) -> Pixel {
        let h = abs(limb(x, y))
        if h == 0 { return (RGB(255, 194, 134), 1) }
        return (RGB(253, 61, 71), 0.92 * exp(-h / 6) + 0.08 * exp(-h / 27))
    }

    static func paint(_ width: Int, _ height: Int, _ shade: (Int, Int) -> Pixel) -> SKTexture {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let data = context.data!.assumingMemoryBound(to: UInt8.self)
        for y in 0..<height {
            var offset = (height - 1 - y) * context.bytesPerRow
            for x in 0..<width {
                let (color, alpha) = shade(x, y)
                data[offset] = UInt8(min(255, color.x) * alpha)
                data[offset + 1] = UInt8(min(255, color.y) * alpha)
                data[offset + 2] = UInt8(min(255, color.z) * alpha)
                data[offset + 3] = UInt8(255 * alpha)
                offset += 4
            }
        }
        let texture = SKTexture(cgImage: context.makeImage()!)
        texture.filteringMode = .nearest
        return texture
    }
}
