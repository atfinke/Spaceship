import SpriteKit
import UIKit

/// The original one, three, five-block ship. Each cell is one unfiltered art pixel.
@MainActor
final class PixelFleet {
    private typealias Stamp = [[Character]]

    private let hulls: [SKTexture]
    private let flames: [SKTexture]
    private let meteors: [[SKTexture]]
    private let bolt: SKTexture

    init() {
        let hull = Self.stamps(Self.hullSheet)
        let left = hull[1].map { Array($0.reversed()) }
        hulls = [left, hull[0], hull[1]].map { Self.texture($0, palette: Self.enamel) }
        flames = Self.stamps(Self.jetSheet).map { Self.texture($0, palette: Self.enamel) }
        bolt = Self.texture(Self.stamps(Self.boltSheet)[0], palette: Self.enamel)

        let stones = Self.stamps(Self.stoneSheet)
        meteors = Self.rockColors.enumerated().map { index, colors in
            var palette = Dictionary(uniqueKeysWithValues: zip("01234567cbrolw", colors))
            palette["h"] = 0xc5b3ee // A glint from the planet along the lower edge.
            let base = stones[index % 2]
            let reverseCracks = index == 1 || index == 2
            let damaged = stones.dropFirst(2).map { split in
                var face = base
                for y in face.indices {
                    for x in face[y].indices where face[y][x] != "." {
                        let crack = split[y][reverseCracks ? face[y].count - 1 - x : x]
                        if crack != "." { face[y][x] = crack }
                    }
                }
                return face
            }
            return ([base] + damaged).map { Self.texture($0, palette: palette) }
        }
    }

    func ship(bank: Int) -> SKTexture { hulls[bank.signum() + 1] }
    func plume(frame: Int) -> SKTexture { flames[max(0, frame) % flames.count] }
    func rock(variant: Int, damage: Int) -> SKTexture {
        meteors[max(0, variant) % meteors.count][min(2, max(0, damage))]
    }
    func shot() -> SKTexture { bolt }

    // Each column is a frame, read from the nose down to the exhaust.
    private static func stamps(_ sheet: String) -> [Stamp] {
        let rows = sheet.split(separator: "\n").map { line in
            line.split(separator: " ").map { Array($0) }
        }
        return rows[0].indices.map { column in rows.map { $0[column] } }
    }

    private static func texture(_ frame: Stamp, palette: [Character: UInt32]) -> SKTexture {
        let colors = palette.mapValues { rgb in
            UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
                    blue: CGFloat(rgb & 255) / 255, alpha: 1).cgColor
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let size = CGSize(width: frame[0].count, height: frame.count)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            context.setShouldAntialias(false)
            for (y, row) in frame.enumerated() {
                assert(row.count == frame[0].count)
                for (x, ink) in row.enumerated() where ink != "." {
                    guard let color = colors[ink] else { assertionFailure("Unknown color"); continue }
                    context.setFillColor(color)
                    context.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        return texture
    }

    private static let enamel: [Character: UInt32] = [
        "W": 0xffffff, "i": 0xe5f7ff, "a": 0xbad9ff, "b": 0x84a5ea, "c": 0x565fb1,
        "d": 0x262b62, "k": 0x111944, "u": 0x2ecfff, "v": 0x0071db, "x": 0x9ff5ff,
        "l": 0xffed63, "o": 0xffab26, "e": 0xff5b2a, "r": 0xd92d45, "y": 0xfffcdf,
        "f": 0x3787fe, "s": 0x2ab6ff, "q": 0x55f4ff, "t": 0x174df9
    ]

    // Four kinds of ore, all lit by the same amber sun and violet planet.
    private static let rockColors: [[UInt32]] = [
        [0x26173a, 0x451f46, 0x71354e, 0xa44c50, 0xd36953, 0xfa9163, 0xffbe72,
         0xffefba, 0x755799, 0xb789c4, 0xe82d1a, 0xff8416, 0xffd645, 0xffffcd],
        [0x26173a, 0x471e48, 0x713756, 0xa64b67, 0xd16974, 0xf98b77, 0xffb879,
         0xffefc1, 0x775299, 0xaf84c0, 0xe82d1a, 0xff8416, 0xffd645, 0xffffcd],
        [0x26173a, 0x442543, 0x70324f, 0x96505c, 0xc86e64, 0xe99072, 0xffb98d,
         0xffeacd, 0x61579a, 0x997fca, 0xe82d1a, 0xff8416, 0xffd645, 0xffffcd],
        [0x26173a, 0x451f46, 0x71364e, 0xa45554, 0xd37158, 0xfa9a62, 0xffca7c,
         0xffefba, 0x755799, 0xb789c4, 0xe82d1a, 0xff8416, 0xffd645, 0xffffcd]
    ]

    private static let hullSheet = """
    ..........WWWWi.......... ............WWWWi........
    ..........WWiWa.......... ............WWiWa........
    ..........WWiWa.......... ............WWiWa........
    ..........WWWWa.......... ............WWWWa........
    ..........iWWia.......... ......WWWWWWiWWia........
    .....WWWWWiiiiiWWWWi..... ......WWWWiiiiiiiWWWW....
    .....WWWWibbbbbiWWWa..... ......WWWWibbbbbiWWWa....
    .....WWWicdddddciWia..... ......WWWicdddddciWia....
    .....WWiikWxuuukiWia..... ......WWiikWxuuukiWia....
    .....aaiikxuuvvkWiaa..... .WWWWWbaiikxuuvvkWiaa....
    WWWWWWWiikuvvvvkbbiWWWWWi .WiWWWWiikuvvvvkbbiia....
    WiWWWiiWaikdddkiaiWiiWWia .WiWWaWWiakdddkiaiWWiWWi.
    WiWWaWWaabWiiiWbaaWiaWWia .iaaaaWWaaWiiiWbaaWiaWia.
    iiaaaaiaddbbbbbddaiaaaaab .uxbbbaiadbbbbbddaiaaWia.
    uxbbbaacdkdddddkdcaabbbxu ......acdkdddddkdcaibaab.
    ........dcbaaaabd........ ........dcbaaaabd.abbbxu.
    .........dolllod......... .........dolllod.........
    """

    private static let jetSheet = """
    ..olllo.. ..olllo.. ..olllo.. ..olllo.. ..olllo.. ..olllo..
    .olyyylo. .olyyylo. .olyyylo. .olyyylo. .olyyylo. .olyyylo.
    .olyyylo. .olyyylo. .olyyyloe .olyyylo. .olyyyle. .olyyyle.
    .olyylle. .olyyloe. .olyyyloe .olyyylor .olyyyle. .ollyylo.
    elllyylo. .olyyloer ..olyyloe eolyyylor eollyylo. .olyyllo.
    eollyllo. .ollylloe .ollylloe eollylloe eolyyllo. .olyylloe
    .olylloe. .ollylloe .elyylle. .ollylloe rollylloe elllylloe
    .ollyloe. .eollyloe .eollyoe. .olyllee. rolyyllor eolllloe.
    .roolloer ..eollyoe .eollore. .elyyloe. .eollyloe eolyllee.
    ..eolooe. ..eolllor .reolor.. .eollore. .reoloor. eollore..
    ..eoloe.. ..reollo. ..eoloo.. .reoloe.. ..eollo.. ..eoloe..
    ..eoooe.. ...eoloe. ..eoloe.. ..eoloe.. ..eoloe.. ..eoooe..
    ..reooe.. ...eooe.. ...eoe... ..eoooe.. ..roooe.. ..rooe...
    ...reoe.. ...rooe.. ...ror... ..reoe... ...eoe... ...eo....
    ...eor... ....ee... ....e.... ...ror... ...eor... ...ee....
    ....e.... ....re... ......... ...ro.... ....r.... ....r....
    ....r.... .e...r... ....o.... ....e.... ......... ......e..
    ..r...... ......... .....e... ..r...... ...e..... .........
    .....e... ....e.... ......... ......r.. .....r... ..r......
    ....r.... ..r...... ...r..... ....e.... r........ ....e....
    """

    private static let boltSheet = """
    .sss.
    sWWWs
    sWWWs
    sWWWs
    fsqsf
    fsqsf
    .ftf.
    .ttt.
    ..t..
    """

    // Two chipped silhouettes, followed by a hairline fracture and the final split.
    private static let stoneSheet = """
    .....0000000000..0000.... ....0000000000........... ......................... ........rwr..............
    ...0077777666650055660... ..00777777777600000000... ......................... ........rlor.............
    ..077655555555545555560.. .0777666666555677666650.. ......................... ........rolor............
    .07765555555444444334550. .07665555554445555445560. ......................... .........rolor...........
    .07655443333344433332250. .07655444444444443334450. ......................... ..........rolor..........
    .07654321111233433422230. .07654444444443332233430. ......................... ...........rllor.........
    .07543211111123334432230. 076554433444431112233330. ......................... ............rwlor........
    .07543211111223333322130. 076544433333334443333230. ......................... ............rllor........
    075543211222234333222210. 076544543333334433322230. ..............r.......... ............rolor........
    075544322222343333221210. 075544433334333333222210. .............or.......... ...........rolor.........
    075544443334553322112210. 075443333333333222222110. ............ror.......... orr........rlor..........
    .06444455555433222112230. 07543333322232222222111c0 ...........ror........... rolorr....rlor...........
    .043444444433323322113cc0 0644322311122222222111cc0 ..........rlor........... .rolwloorrwwor...........
    0643433333333222211111cc0 0644322111111222221111cc0 ..........rowor.......... ...rrolwlolwwor..........
    0643323333432222111111cc0 044332111111112221111ccc0 ...........rolor......... ......rrrrolwwor.........
    06433223333222221111111c0 .033321111111222211111c0. ............rwlor........ ..........rolwllorr......
    04433222222221222111111c0 .0222221122222222211110.. ...........rolor......... ..........rwwlorwllor....
    0343222222111122221111cc0 ..0212222222233321111cc0. ..........rowor.......... .........rowlor.rolwoorr.
    03322222211111222211ccc0. .02cc3323333443221111cc0. .........rowor........... ........rolwor.....rollor
    0322222222211221111cccb0. .03cc144433332221111ccb0. ........rowor............ .......rolwor........ror.
    .02112222333333111cccbb0. .03ccc1111111111111ccbb0. ........rolor............ .......rollor............
    .0cc11122211111111ccccb0. ..0bbbccc11111111cccbb0.. .........rllor........... ........rolwor...........
    ..0bbcccccc1111cccccb00.. ...000bbcccccccbbbb000... .........rowlor.......... .........rowlor..........
    ...000bhhhhhccccbbb00.... ......00hhhhb000000...... ..........rowor.......... ..........rowor..........
    ......0000000000000...... ........00000............ ...........rwr........... ...........rwr...........
    """
}
