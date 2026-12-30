import SwiftUI

/// Buttons own only their visible hit regions. A drag starting anywhere else
/// goes directly to the game, including drags over the big start/retry prompt.
struct Dashboard: View {
    @ObservedObject var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var confirmEnd = false

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let top = proxy.safeAreaInsets.top
            let full = h + top + proxy.safeAreaInsets.bottom
            let u = max(0.4, min(w / 390, full / 690))
            let menu = game.panel != nil || game.mode == .paused
            ZStack {
                if menu {
                    Color.ink.opacity(0.82).ignoresSafeArea().allowsHitTesting(false)
                }
                if let panel = game.panel {
                    FlightPanel(game: game, panel: panel, unit: min(1.3, u))
                } else {
                    if game.mode != .impact {
                        header(width: w, unit: u)
                            .position(x: w / 2, y: 30 * max(1, min(u, 1.3)))
                    }
                    switch game.mode {
                    case .title:
                        logo(unit: u)
                            .position(x: w / 2, y: full * 0.332 - top)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("A Simple Spaceship Game")
                            .allowsHitTesting(false)
                        Prompt(text: "DRAG TO FLY", unit: u)
                            .position(x: w / 2, y: full * 0.922 - top)
                            .allowsHitTesting(false)
                        caption("Don’t let any asteroids through", unit: u)
                            .position(x: w / 2, y: full * 0.756 - top)
                            .allowsHitTesting(false)
                    case .playing:
                        if game.showHint {
                            Prompt(text: "DRAG TO STEER", unit: u)
                                .position(x: w / 2, y: full * 0.924 - top)
                                .allowsHitTesting(false)
                        }
                    case .paused:
                        paused(unit: u)
                            .position(x: w / 2, y: full * 0.485 - top)
                        Prompt(text: "DRAG TO RESUME", unit: u)
                            .position(x: w / 2, y: full * 0.922 - top)
                            .allowsHitTesting(false)
                    case .impact:
                        EmptyView()
                    case .result:
                        result(unit: u)
                            .position(x: w / 2, y: full * 0.47 - top)
                            .allowsHitTesting(false)
                            .transition(.opacity.combined(with: .scale(scale: reducedMotion ? 1 : 0.94)))
                        if let run = game.lastRun {
                            let count = "\(run.destroyed) asteroid" + (run.destroyed == 1 ? "" : "s")
                            let saves = run.saves > 0 ? "   •   \(run.saves) close save" + (run.saves == 1 ? "" : "s") : ""
                            caption("Wave \(run.wave)   •   \(count)\(saves)", unit: u)
                                .position(x: w / 2, y: full * 0.739 - top)
                                .allowsHitTesting(false)
                        }
                        Prompt(text: "DRAG TO RETRY", unit: u)
                            .position(x: w / 2, y: full * 0.922 - top)
                            .allowsHitTesting(false)
                    }
                }
            }
            .frame(width: w, height: h)
            .animation(game.mode == .result ? .easeOut(duration: 0.16) : nil, value: game.mode)
            .animation(.easeOut(duration: 0.13), value: game.panel)
        }
        .confirmationDialog("End this flight?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End Flight", role: .destructive) { game.home() }
            Button("Keep Playing", role: .cancel) {}
        }
    }

    private func logo(unit u: CGFloat) -> some View {
        VStack(spacing: 10 * u) {
            HStack(spacing: 13 * u) {
                Wing(unit: u)
                PixelText("A SIMPLE", height: 15 * u, finish: .violet, spacing: 2.4)
                Wing(unit: u).scaleEffect(x: -1, y: 1)
            }
            PixelText("SPACESHIP", height: 42 * u, finish: .chrome)
            PixelText("GAME", height: 37 * u, finish: .amber, spacing: 1.85)
        }
        .shadow(color: .ink, radius: 7 * u, y: 3 * u)
    }

    private func header(width: CGFloat, unit: CGFloat) -> some View {
        let u = min(1.35, unit)
        return ZStack {
            if game.mode == .playing {
                PixelText(String(format: "%04d", game.score), height: 25 * u)
                    .shadow(color: .ink, radius: 4)
                    .accessibilityLabel("Score \(game.score)")
                    .accessibilityIdentifier("score")
                    .allowsHitTesting(false)
            }
            HStack {
                if game.mode == .playing {
                    HStack(spacing: 6 * u) {
                        PixelText("WAVE", height: 10 * u, finish: .violet)
                        PixelText("\(game.wave)", height: 13 * u, finish: .aqua)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Wave \(game.wave)")
                    .allowsHitTesting(false)
                } else if game.mode == .title {
                    control("trophy.fill", label: "High scores", id: "scores", tint: .sun,
                            value: game.log.best, unit: u) { game.show(.scores) }
                } else {
                    control("house.fill", label: "Home", id: "home", unit: u) {
                        if game.mode == .paused {
                            confirmEnd = true
                        } else {
                            game.home()
                        }
                    }
                }
                Spacer()
                if game.mode == .playing {
                    control("pause.fill", label: "Pause", id: "pause", unit: u) { game.pause() }
                } else if game.mode == .result {
                    control("trophy.fill", label: "High scores", id: "scores", tint: .sun,
                            unit: u) { game.show(.scores) }
                } else {
                    control("gearshape.fill", label: "Settings", id: "settings", unit: u) {
                        game.show(.settings)
                    }
                }
            }
        }
        .padding(.horizontal, 17 * u)
        .frame(width: width)
    }

    private func control(_ icon: String, label: String, id: String, tint: Color = .white,
                         value: Int? = nil, unit u: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9 * u) {
                Image(systemName: icon).font(.system(size: 18 * u, weight: .bold)).foregroundStyle(tint)
                if let value, value > 0 {
                    PixelText(String(format: "%04d", value), height: 13 * u)
                }
            }
            .padding(.horizontal, 12 * u)
            .frame(minWidth: max(44, 43 * u), minHeight: max(44, 43 * u))
            .background(Color.ink.opacity(0.68), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.23), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
        .accessibilityLabel(label)
    }

    private func caption(_ text: String, unit: CGFloat) -> some View {
        Text(text)
            .font(.system(size: 16 * unit, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: .ink, radius: 3)
    }

    private func paused(unit u: CGFloat) -> some View {
        VStack(spacing: 24 * u) {
            PixelText("PAUSED", height: 36 * u, finish: .chrome)
            caption("Wave \(game.wave)   •   \(game.score) points", unit: u)
        }
        .allowsHitTesting(false)
    }

    private func result(unit u: CGFloat) -> some View {
        VStack(spacing: 18 * u) {
            PixelText("GAME OVER", height: 32 * u, finish: .chrome)
            caption(game.collision ? "Hit an asteroid" : "An asteroid got through", unit: u)
            let digits = String(format: "%04d", game.score)
            PixelText(digits, height: min(53, 368 / CGFloat(digits.count)) * u, finish: .amber)
                .padding(.top, 14 * u)
                .accessibilityLabel("Score \(game.score)")
            HStack(spacing: 9 * u) {
                Image(systemName: "trophy.fill").font(.system(size: 16 * u)).foregroundStyle(Color.sun)
                PixelText(game.isRecord ? "NEW BEST" : "BEST \(game.log.best)",
                          height: 15 * u, finish: game.isRecord ? .amber : .white)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("best")
        }
        .shadow(color: .ink, radius: 6)
    }
}

private struct Wing: View {
    let unit: CGFloat
    var body: some View {
        HStack(spacing: 3 * unit) {
            ForEach(0..<3) { x in
                Rectangle().fill(Color.ice.opacity([0.4, 0.7, 1][x]))
                    .frame(width: CGFloat([4, 6, 18][x]) * unit, height: 3 * unit)
            }
        }
    }
}

private struct Prompt: View {
    let text: String
    let unit: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var open = false

    var body: some View {
        HStack(spacing: 14 * unit) {
            arrows.scaleEffect(x: -1, y: 1).offset(x: (open ? -4 : 0) * unit)
            PixelText(text, height: 17 * unit, spacing: 1.75)
            arrows.offset(x: (open ? 4 : 0) * unit)
        }
        .shadow(color: .ink, radius: 5)
        .onAppear {
            guard !reducedMotion else { return }
            withAnimation(.easeInOut(duration: 0.76).repeatForever(autoreverses: true)) { open = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private var arrows: some View {
        Canvas { context, size in
            for x in [0, 1] {
                for row in 0..<5 {
                    let dx = 2 - abs(row - 2) + x * 3
                    let rect = CGRect(x: CGFloat(dx) * 3 * unit, y: CGFloat(row) * 3 * unit,
                                      width: 4 * unit, height: 3.2 * unit)
                    context.fill(Path(rect), with: .color(.ice.opacity(x == 1 ? 1 : 0.55)))
                }
            }
        }.frame(width: 19 * unit, height: 15 * unit)
    }
}
