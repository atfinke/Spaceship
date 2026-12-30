import SwiftUI
import SpriteKit

@main
struct SpaceshipApp: App {
    var body: some Scene { WindowGroup { Cockpit() } }
}

private struct Cockpit: View {
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @StateObject private var game = GameSession()

    var body: some View {
        ZStack {
            Color("Night").ignoresSafeArea()
            FlightView(scene: game.scene).ignoresSafeArea()
            Dashboard(game: game)
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onChange(of: phase, initial: true) { _, phase in
            game.setActive(phase == .active)
        }
        .onChange(of: reducedMotion, initial: true) { _, reduce in
            game.scene.reducedMotion = reduce
        }
    }
}

private struct FlightView: UIViewRepresentable {
    let scene: FlightScene

    func makeUIView(context: Context) -> SKView {
        let view = SkyView()
        view.ignoresSiblingOrder = true
        view.isMultipleTouchEnabled = false
        view.backgroundColor = UIColor(named: "Night")
        view.preferredFramesPerSecond = 30
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ view: SKView, context: Context) {}
}

private final class SkyView: SKView {
    override func layoutSubviews() {
        super.layoutSubviews()
        (scene as? FlightScene)?.fit(to: bounds.size)
    }
}
