import SwiftUI

struct FlightPanel: View {
    @ObservedObject var game: GameSession
    let panel: GameSession.Panel
    let unit: CGFloat

    var body: some View {
        VStack(spacing: 26 * unit) {
            PixelText(panel == .settings ? "SETTINGS" : "HIGH SCORES", height: 25 * unit, finish: .chrome)
            if panel == .settings {
                VStack(spacing: 12 * unit) {
                    toggle("Sound", icon: game.sound ? "speaker.wave.2.fill" : "speaker.slash.fill",
                           enabled: game.sound, action: game.toggleAudio)
                    toggle("Haptics", icon: "iphone.radiowaves.left.and.right",
                           enabled: game.haptics, action: game.toggleHaptics)
                }
            } else if !game.log.flights.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(game.log.flights.enumerated()), id: \.offset) { index, run in
                        HStack {
                            PixelText("\(index + 1)", height: 16 * unit, finish: index == 0 ? .amber : .violet)
                            Spacer()
                            Text("Wave \(run.wave)")
                                .font(.system(size: 15 * unit, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.mist)
                            Spacer()
                            PixelText(String(format: "%04d", run.score), height: 19 * unit,
                                      finish: index == 0 ? .amber : .white)
                        }
                        .frame(height: 44 * unit)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Rank \(index + 1), wave \(run.wave), \(run.score) points")
                    }
                }
                .padding(.horizontal, 14 * unit)
            }
            Text(note)
                .font(.system(size: 16 * unit, weight: .medium, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.mist)
                .lineSpacing(4 * unit)
                .fixedSize(horizontal: false, vertical: true)
            if panel == .scores, let service = game.gameCenter {
                LeaderboardButton(service: service) {
                    service.open(from: game.scene.view?.window?.rootViewController)
                }
            }
            Button {
                game.show(nil)
            } label: {
                PixelText("DONE", height: 15 * unit, finish: .aqua)
                    .frame(minWidth: 140 * unit, minHeight: max(44, 49 * unit))
                    .background(Color.ice.opacity(0.12), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.ice.opacity(0.55)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("done")
            .accessibilityLabel("Done")
        }
        .frame(width: 310 * unit)
    }

    private var note: String {
        if panel == .settings {
            return "Drag anywhere to steer. Your ship fires automatically. Stop every asteroid before it reaches the planet."
        }
        if game.log.flights.isEmpty {
            return "Blast an asteroid for 7 points. A last-second save earns 14. Your five best flights will appear here."
        }
        return "7 points per asteroid. A last-second save doubles it to 14."
    }

    private func toggle(_ title: String, icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 0) {
            Button(action: action) {
                Label(title, systemImage: icon)
                    .font(.system(size: 18 * unit, weight: .semibold, design: .rounded))
                    .padding(.leading, 16 * unit)
                    .frame(maxWidth: .infinity, minHeight: 58 * unit, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
            Toggle(title, isOn: Binding(get: { enabled }, set: { on in
                if on != enabled { action() }
            }))
            .labelsHidden()
            .tint(Color.indigo)
            .padding(.trailing, 16 * unit)
            .accessibilityIdentifier(title.lowercased())
        }
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16 * unit))
    }
}
