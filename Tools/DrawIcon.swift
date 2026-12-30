// Run with xcrun swift Tools/DrawIcon.swift <output-directory> [A|B|C]
// Without a letter, draw the three masters and their light/dark comparison sheet.
import AppKit
import ImageIO
import UniformTypeIdentifiers

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func ink(_ rgb: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: sRGB, components: [
        CGFloat(rgb >> 16) / 255,
        CGFloat((rgb >> 8) & 255) / 255,
        CGFloat(rgb & 255) / 255,
        alpha
    ])!
}

struct Canvas {
    let context: CGContext

    init(width: Int = 1024, height: Int = 1024) {
        context = CGContext(data: nil, width: width, height: height,
                            bitsPerComponent: 8, bytesPerRow: width * 4, space: sRGB,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        context.setShouldAntialias(false)
    }

    func tile(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              _ color: Int, _ opacity: CGFloat = 1) {
        context.setFillColor(ink(color, opacity))
        context.fill(CGRect(x: x, y: y, width: w, height: h))
    }

    func sky(_ colors: [Int]) {
        let gradient = CGGradient(colorsSpace: sRGB, colors: colors.map { ink($0) } as CFArray, locations: nil)!
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 1024), options: [])
    }

    func light(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: Int, _ strength: CGFloat) {
        let center = CGPoint(x: x, y: y)
        let colors = [ink(color, strength), ink(color, strength * 0.47), ink(color, 0)] as CFArray
        let gradient = CGGradient(colorsSpace: sRGB, colors: colors, locations: [0, 0.36, 1])!
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                  endCenter: center, endRadius: radius, options: [])
    }

    func glint(_ x: CGFloat, _ y: CGFloat, _ u: CGFloat, _ color: Int = 0xC8EDFF) {
        light(x, y, 5 * u, color, 0.24)
        tile(x - u / 2, y - 2.5 * u, u, 5 * u, color)
        tile(x - 1.5 * u, y - u / 2, 3 * u, u, color)
        tile(x - u / 2, y - u / 2, u, u, 0xFFFFFF)
    }

    func stars() {
        let lights: [(CGFloat, CGFloat, CGFloat)] = [
            (104, 337, 12), (143, 205, 8), (316, 128, 14), (164, 412, 7),
            (660, 76, 9), (779, 237, 10), (909, 181, 15), (958, 426, 8),
            (881, 759, 13), (244, 871, 12), (335, 934, 8), (75, 706, 8)
        ]
        for (x, y, size) in lights {
            tile(x, y, size, size, 0xB5D2FF, size / 19)
        }
    }

    func sprite(_ pixels: [String], palette: [Character: Int],
                x: CGFloat, y: CGFloat, unit: CGFloat) {
        for (row, line) in pixels.enumerated() {
            let offset = x - CGFloat(line.count) * unit / 2
            for (column, symbol) in line.enumerated() where symbol != "." {
                tile(offset + CGFloat(column) * unit, y + CGFloat(row) * unit,
                     unit, unit, palette[symbol]!)
            }
        }
    }
}

extension Canvas {
    // Center the five-, fifteen- and twenty-five-dot rows just as in the game.
    func rocket(_ x: CGFloat, _ y: CGFloat, unit: CGFloat, trailing: Bool = false) {
        let palette: [Character: Int] = [
            "W": 0xFFFFFF, "i": 0xE5F7FF, "a": 0xBAD9FF, "b": 0x84A5EA,
            "c": 0x565FB1, "d": 0x262B62, "k": 0x111944, "u": 0x2ECFFF,
            "v": 0x0071DB, "x": 0x9FF5FF, "l": 0xFFED63, "o": 0xFFAB26,
            "e": 0xFF5B2A, "r": 0xD92D45, "y": 0xFFFCDF
        ]
        let hull = [
            "WWWWi", "WWiWa", "WWiWa", "WWWWa", "iWWia",
            "WWWWWiiiiiWWWWi", "WWWWibbbbbiWWWa", "WWWicdddddciWia",
            "WWiikWxuuukiWia", "aaiikxuuvvkWiaa",
            "WWWWWWWiikuvvvvkbbiWWWWWi", "WiWWWiiWaikdddkiaiWiiWWia",
            "WiWWaWWaabWiiiWbaaWiaWWia", "iiaaaaiaddbbbbbddaiaaaaab",
            "uxbbbaacdkdddddkdcaabbbxu", "dcbaaaabd", "dolllod"
        ]
        let fire = [
            "olyyylo",
            "eolyyyloe", "eolyyloe.", ".eollyloe", ".rolyloe.", "..eoloo.."
        ] + (trailing
            ? ["..eoloe..", "..rolor..", "...eloe..", "..reooe..", "...eoe...",
               "...eoe...", "...rer...", "....e....", "....r...."]
            : ["..reoee..", "...eo....", "....e....", "....r...."])
        let nozzle = y + 17 * unit
        light(x, nozzle + 3 * unit, unit * 10, 0xFF3A58, 0.55)
        light(x, nozzle + unit, unit * 5, 0xFF902C, 0.88)
        sprite(hull + fire, palette: palette, x: x, y: y, unit: unit)
    }

    // A. The old white mark at liftoff.
    func liftoff() {
        sky([0x06071E, 0x151346, 0x090723])
        light(494, 434, 575, 0x474BF2, 0.78)
        light(508, 430, 345, 0x05D7FF, 0.5)
        stars()
        glint(234, 249, 18)
        glint(796, 373, 13, 0xFFCA76)
        glint(752, 778, 9)
        rocket(512, 169, unit: 30)
        tile(306, 740, 17, 17, 0xFFB542)
        tile(383, 823, 25, 25, 0xFF7644)
        tile(652, 764, 18, 18, 0xFFD67B)
        tile(578, 935, 16, 16, 0xFF5837)
    }

    // B. Break out of the atmosphere on a diagonal.
    func breakaway() {
        sky([0x0D0A3B, 0x31249A, 0x060930])
        light(910, 170, 923, 0x1254D7, 0.67)
        light(218, 752, 613, 0xF52989, 0.73)
        stars()
        glint(359, 167, 15)
        glint(872, 555, 20, 0x6CFEFF)
        context.saveGState()
        context.translateBy(x: 585, y: 444)
        context.rotate(by: .pi / 4)
        for (x, y, length) in [(-514, -315, 255), (-448, 49, 212),
                               (-334, 327, 275), (-232, 526, 190),
                               (259, 269, 240), (425, -186, 126)] {
            tile(CGFloat(x), CGFloat(y), 20, CGFloat(length), 0xA3D7FF, 0.54)
        }
        tile(-174, 463, 32, 192, 0xFF9C44)
        tile(170, 362, 32, 96, 0xFB6355)
        tile(108, 573, 32, 192, 0xFF8794)
        rocket(0, -273, unit: 32, trailing: true)
        context.restoreGState()
    }

    // C. Leave the beam as sky between the two halves of a meteor.
    func split() {
        sky([0x21103F, 0x231985, 0x0B113F])
        light(515, 460, 530, 0x116DFE, 0.82)
        light(512, 201, 430, 0xF54651, 0.71)
        stars()
        glint(152, 465, 15)
        glint(834, 521, 14)
        let lava: [Character: Int] = [
            "a": 0x71426F, "b": 0xB55258, "c": 0xED6752, "d": 0xFFAC60,
            "e": 0xFFEC9F, "f": 0x401F4D, "g": 0xFFEBDC
        ]
        sprite([
            "...cddde", ".cccbcde", ".bbaacd.", "cbbaaacg",
            "bbafabde", "baafacg.", ".aabbd..", "..aad..."
        ], palette: lava, x: 321, y: 96, unit: 30)
        sprite([
            "...eddc..", "..edddcc.", "..dcbbacc", ".edcbaabc",
            ".gbafaaab", "..ecafaba", ".gdbabaa.", "..edbfaa.", "....eba.."
        ], palette: lava, x: 696, y: 110, unit: 30)
        light(512, 277, 213, 0x10DFFF, 0.98)
        tile(480, 110, 64, 297, 0x24CEFF)
        tile(499, 110, 26, 246, 0xF7FFFF)
        glint(512, 202, 51, 0xC3FFFF)
        tile(323, 379, 32, 32, 0xFF9644)
        tile(792, 415, 18, 18, 0xFFCE61)
        rocket(512, 453, unit: 22)
    }
}

func sheet(_ icons: [CGImage]) -> CGImage {
    let page = Canvas(width: 720, height: 440)
    let context = page.context
    page.tile(0, 0, 720, 240, 0xDADEEA)
    page.tile(0, 240, 720, 100, 0xFFFFFF)
    page.tile(0, 340, 720, 100, 0x000000)
    context.setShouldAntialias(true)
    context.interpolationQuality = .high
    for (index, icon) in icons.enumerated() {
        for (side, centerY) in [(200, 120), (60, 290), (60, 390)] {
            let half = CGFloat(side) / 2
            let box = CGRect(x: -half, y: -half, width: CGFloat(side), height: CGFloat(side))
            context.saveGState()
            context.translateBy(x: 120 + CGFloat(index) * 240, y: CGFloat(centerY))
            context.scaleBy(x: 1, y: -1)
            context.addPath(CGPath(roundedRect: box, cornerWidth: half * 0.46,
                                   cornerHeight: half * 0.46, transform: nil))
            context.clip()
            context.draw(icon, in: box)
            context.restoreGState()
        }
    }
    return context.makeImage()!
}

func write(_ image: CGImage, to url: URL) throws {
    guard let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(file, image, nil)
    guard CGImageDestinationFinalize(file) else { throw CocoaError(.fileWriteUnknown) }
}

let args = CommandLine.arguments
let variants = ["A", "B", "C"]
guard (args.count == 2 || (args.count == 3 && variants.contains(args[2]))) else {
    throw CocoaError(.fileWriteInvalidFileName, userInfo: [NSLocalizedDescriptionKey:
        "Usage: xcrun swift Tools/DrawIcon.swift <output-directory> [A|B|C]"])
}
let destination = URL(fileURLWithPath: args[1], isDirectory: true)
try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
var masters: [CGImage] = []
for name in variants where args.count == 2 || args[2] == name {
    let canvas = Canvas()
    switch name {
    case "A": canvas.liftoff()
    case "B": canvas.breakaway()
    default: canvas.split()
    }
    let master = canvas.context.makeImage()!
    try write(master, to: destination.appendingPathComponent(name + ".png"))
    masters.append(master)
}
if masters.count == 3 {
    try write(sheet(masters), to: destination.appendingPathComponent("Preview.png"))
}
