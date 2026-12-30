import SwiftUI

extension Color {
    static let ink = Color(red: 0.05, green: 0.045, blue: 0.17)
    static let mist = Color(red: 0.75, green: 0.84, blue: 1)
    static let sun = Color(red: 1, green: 0.81, blue: 0.29)
    static let ice = Color(red: 0.4, green: 0.95, blue: 1)
}

/// A compact arcade alphabet. Each number represents one five-bit scan line.
/// The same silhouettes work as a beveled title and as a flat score display.
struct PixelText: View {
    enum Finish { case white, chrome, amber, aqua, violet }

    let text: String
    let height: CGFloat
    let finish: Finish
    let spacing: CGFloat

    init(_ text: String, height: CGFloat, finish: Finish = .white, spacing: CGFloat = 1.45) {
        self.text = text.uppercased()
        self.height = height
        self.finish = finish
        self.spacing = spacing
    }

    var body: some View {
        let depth: CGFloat = (finish == .chrome || finish == .amber) ? 1.18 : 0.5
        let width = CGFloat(text.count) * (5 + spacing) - spacing + 0.45
        let unit = height / 7.32
        Canvas { context, size in
            let step = size.height / (7.32 + depth)
            var path = Path()
            for (index, char) in text.enumerated() {
                guard let glyph = Self.letters[char] else { continue }
                let x = CGFloat(index) * (5 + spacing)
                for (row, bits) in glyph.enumerated() {
                    for bit in 0..<5 where (bits & (16 >> bit)) != 0 {
                        path.addRect(CGRect(x: (x + CGFloat(bit)) * step, y: CGFloat(row) * step,
                                            width: step * 1.45, height: step * 1.32))
                    }
                }
            }
            let style = FillStyle(eoFill: false, antialiased: false)
            func offset(_ rows: CGFloat) -> Path {
                path.applying(CGAffineTransform(translationX: 0, y: step * rows))
            }
            let shade = finish == .amber ? Color(red: 0.58, green: 0.15, blue: 0.24)
                                         : Color(red: 0.16, green: 0.13, blue: 0.48)
            context.fill(offset(depth), with: .color(shade), style: style)
            if depth > 1 {
                context.fill(offset(depth * 0.53), with: .color(finish == .amber ? .orange : .indigo), style: style)
            }
            let colors: [Color]
            switch finish {
            case .white: colors = [.white, .white]
            case .chrome: colors = [.white, .white, Color(red: 0.57, green: 0.86, blue: 1)]
            case .amber: colors = [Color(red: 1, green: 0.98, blue: 0.72), .sun, .orange]
            case .aqua: colors = [.white, .ice]
            case .violet: colors = [.white, Color(red: 0.76, green: 0.68, blue: 1)]
            }
            let gradient = Gradient(colors: colors)
            context.fill(path, with: .linearGradient(gradient, startPoint: .zero,
                                                       endPoint: CGPoint(x: 0, y: step * 7.32)), style: style)
        }
        .frame(width: width * unit, height: height + depth * unit)
        .accessibilityLabel(text)
    }

    private static let letters: [Character: [Int]] = [
        "A": [14,17,17,31,17,17,17], "B": [30,17,17,30,17,17,30],
        "C": [15,16,16,16,16,16,15], "D": [30,17,17,17,17,17,30],
        "E": [31,16,16,30,16,16,31], "F": [31,16,16,30,16,16,16],
        "G": [15,16,16,23,17,17,15], "H": [17,17,17,31,17,17,17],
        "I": [31,4,4,4,4,4,31], "J": [31,2,2,2,2,18,12],
        "K": [17,18,20,24,20,18,17], "L": [16,16,16,16,16,16,31],
        "M": [17,27,21,21,17,17,17], "N": [17,25,25,21,19,19,17],
        "O": [14,17,17,17,17,17,14], "P": [30,17,17,30,16,16,16],
        "Q": [14,17,17,17,21,18,13], "R": [30,17,17,30,20,18,17],
        "S": [15,16,16,14,1,1,30], "T": [31,4,4,4,4,4,4],
        "U": [17,17,17,17,17,17,14], "V": [17,17,17,17,17,10,4],
        "W": [17,17,17,21,21,21,10], "X": [17,17,10,4,10,17,17],
        "Y": [17,17,10,4,4,4,4], "Z": [31,1,2,4,8,16,31],
        "0": [14,17,17,17,17,17,14], "1": [4,12,4,4,4,4,14],
        "2": [30,1,1,14,16,16,31], "3": [30,1,1,14,1,1,30],
        "4": [17,17,17,31,1,1,1], "5": [31,16,16,30,1,1,30],
        "6": [14,16,16,30,17,17,14], "7": [31,1,2,4,4,4,4],
        "8": [14,17,17,14,17,17,14], "9": [14,17,17,15,1,1,14],
        "+": [0,4,4,31,4,4,0], "-": [0,0,0,31,0,0,0]
    ]
}
