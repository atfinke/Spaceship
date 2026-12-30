import SpriteKit

/// The same warm and cool light fields are shared by every burst, jet and bolt.
@MainActor
enum Flare {
    enum Impact { case chip, rock, rescue, loss }

    private static let bloom: SKTexture = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 96, height: 96), format: format)
        return SKTexture(image: renderer.image { result in
            let c = result.cgContext
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0.33).cgColor,
                          UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: colors, locations: [0, 0.34, 1])!
            let point = CGPoint(x: 48, y: 48)
            c.drawRadialGradient(gradient, startCenter: point, startRadius: 0,
                                 endCenter: point, endRadius: 48, options: [])
        })
    }()

    static func light(_ color: UIColor, size: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(texture: bloom, color: color, size: CGSize(width: size, height: size))
        node.colorBlendFactor = 1
        node.blendMode = .add
        return node
    }

    static func ember(at p: CGPoint, unit: CGFloat, time: Double, distance: CGFloat) -> SKSpriteNode {
        let side = unit * (0.5 + 0.48 * abs(sin(time * 55)))
        let ember = SKSpriteNode(color: .orange, size: CGSize(width: side, height: side))
        ember.position = CGPoint(x: p.x + 3 * unit * sin(time * 38), y: p.y)
        ember.blendMode = .add
        let drift = SKAction.moveBy(x: unit * 3 * cos(time * 45), y: -unit * distance, duration: 0.34)
        ember.run(.sequence([.group([drift, .fadeOut(withDuration: 0.34)]), .removeFromParent()]))
        return ember
    }

    static func burst(_ kind: Impact, at point: CGPoint, scale: CGFloat, reduced: Bool) -> SKNode {
        let group = SKNode()
        group.position = point
        group.setScale(scale * (reduced ? 0.62 : 1))
        let chip = kind == .chip
        let special = kind == .rescue
        let loss = kind == .loss
        let duration = chip ? 0.18 : (loss ? 0.56 : 0.42)
        let hue = special ? UIColor.cyan : loss ? .systemPink : .orange
        let flash = light(hue, size: chip ? 52 : loss ? 192 : 150)
        flash.alpha = reduced ? 0.25 : 0.82
        flash.run(.group([.fadeOut(withDuration: duration * 0.85),
                          .scale(to: 1.28, duration: duration)]))
        group.addChild(flash)

        let count = reduced ? 4 : chip ? 6 : loss ? 31 : 23
        let colors: [UIColor] = [.white, .systemYellow, hue, .orange, .systemRed]
        for i in 0..<count {
            // Golden-angle scattering gives a consistent silhouette on every display.
            let a = Double(i) * 2.39996 + (point.x + point.y) * 0.1
            let distance = (0.44 + Double(i * 29 % 28) / 36) * (chip ? 24 : loss ? 105 : 72)
            let side = CGFloat(2 + (i * 17 % (chip ? 3 : 6)))
            let fragment = SKSpriteNode(color: colors[i % colors.count], size: CGSize(width: side, height: side))
            fragment.position = CGPoint(x: cos(a) * 4, y: sin(a) * 4)
            fragment.zPosition = CGFloat(i + 1) * 0.01
            fragment.blendMode = i.isMultiple(of: 3) ? .alpha : .add
            group.addChild(fragment)
            let move = SKAction.moveBy(x: cos(a) * distance, y: sin(a) * distance, duration: duration)
            move.timingMode = .easeOut
            let shrink = SKAction.scale(to: 0, duration: duration)
            shrink.timingMode = .easeIn
            fragment.run(.group([move, shrink]))
        }
        group.run(.sequence([.wait(forDuration: duration), .removeFromParent()]))
        return group
    }

    static func reward(_ text: String, rescue: Bool, reduced: Bool) -> SKNode {
        let node = SKNode()
        node.zPosition = 2
        for shadow in [true, false] {
            let label = SKLabelNode(fontNamed: "Menlo-Bold")
            label.text = text
            label.fontSize = rescue ? 19 : 17
            label.fontColor = shadow ? UIColor.black : rescue ? .cyan : .white
            label.zPosition = shadow ? -1 : 0
            label.position.y = shadow ? -2 : 0
            node.addChild(label)
        }
        let duration = rescue ? 0.82 : 0.52
        let lift = SKAction.moveBy(x: 0, y: reduced ? 0 : 26, duration: duration)
        lift.timingMode = .easeOut
        let fade = SKAction.sequence([.wait(forDuration: duration * 0.58),
                                       .fadeOut(withDuration: duration * 0.42)])
        node.run(.sequence([.group([lift, fade]), .removeFromParent()]))
        return node
    }
}
