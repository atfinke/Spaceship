import GameKit
import SwiftUI

/// Disabled in the local build. The signed version can opt in by supplying the
/// leaderboard identifier and Game Center capability together. No automatic
/// sign-in sheet, no historic scores assigned to the next person on this iPad.
@MainActor
final class GameCenter: ObservableObject {
    private let leaderboard: String
    private var connecting = false
    private var attempted = false
    private var flightPlayer: String?
    @Published var notice: String?

    init?(enabled: Bool) {
        guard enabled,
              let id = Bundle.main.object(forInfoDictionaryKey: "SpaceshipLeaderboard") as? String,
              !id.isEmpty, !id.hasPrefix("$") else { return nil }
        leaderboard = id
    }

    func open(from presenter: UIViewController?) {
        guard !connecting else { return }
        notice = nil
        if attempted && GKLocalPlayer.local.isAuthenticated {
            showBoard()
            return
        }
        guard let presenter else { return }
        attempted = true
        connecting = true
        GKLocalPlayer.local.authenticateHandler = { [weak self, weak presenter] controller, _ in
            Task { @MainActor in
                guard let self, self.connecting else { return }
                if let controller, let presenter,
                   presenter.viewIfLoaded?.window != nil, presenter.presentedViewController == nil {
                    presenter.present(controller, animated: true)
                    return
                }
                self.connecting = false
                if GKLocalPlayer.local.isAuthenticated {
                    self.showBoard()
                } else {
                    self.notice = "Game Center is unavailable. You can still play offline."
                }
            }
        }
    }

    func close() { connecting = false }

    private func showBoard() {
        GKAccessPoint.shared.trigger(leaderboardID: leaderboard, playerScope: .global,
                                     timeScope: .allTime, handler: nil)
    }

    func beginFlight() {
        let player = GKLocalPlayer.local
        flightPlayer = attempted && player.isAuthenticated ? player.gamePlayerID : nil
    }

    func submit(_ score: Int) {
        let player = GKLocalPlayer.local
        guard let id = flightPlayer, player.isAuthenticated, player.gamePlayerID == id, score > 0 else { return }
        flightPlayer = nil
        GKLeaderboard.submitScore(score, context: 0, player: player, leaderboardIDs: [leaderboard]) {
            [weak self] error in
            Task { @MainActor in
                self?.notice = error == nil ? nil : "Couldn’t send this score to Game Center."
            }
        }
    }
}

struct LeaderboardButton: View {
    @ObservedObject var service: GameCenter
    let open: () -> Void

    var body: some View {
        Button("Game Center", action: open).foregroundStyle(Color.ice).frame(minHeight: 44)
            .onDisappear { service.close() }
            .alert("Game Center", isPresented: Binding(get: { service.notice != nil },
                                                       set: { if !$0 { service.notice = nil } })) {
                Button("OK") { service.notice = nil }
            } message: { Text(service.notice ?? "") }
    }
}
