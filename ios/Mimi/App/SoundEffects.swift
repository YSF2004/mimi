import AVFoundation

/// Four short, quiet sounds that make key moments feel physical, off unless the person turns them on. They use the "ambient" audio
/// session: they respect the silent switch and mix with music or podcasts instead of stopping them.
enum SoundEffect: String, CaseIterable {
    /// The receipt prints: committing a swap.
    case print = "sfx-print"
    /// A stamp lands: list done, recipe finished.
    case stamp = "sfx-stamp"
    /// Checking a grocery item.
    case tick = "sfx-tick"
    /// Saving a meal.
    case pop = "sfx-pop"
}

final class SoundEffects {
    static let shared = SoundEffects()

    /// Mirrors the person's "Sounds" setting, which is off by default.
    var isEnabled = false

    private var players: [SoundEffect: AVAudioPlayer] = [:]
    private var isPrepared = false

    private init() {}

    func play(_ effect: SoundEffect) {
        guard isEnabled else { return }
        prepareIfNeeded()
        guard let player = players[effect] else { return }
        player.currentTime = 0
        player.play()
    }

    private func prepareIfNeeded() {
        guard !isPrepared else { return }
        isPrepared = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for effect in SoundEffect.allCases {
            guard
                let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"),
                let player = try? AVAudioPlayer(contentsOf: url)
            else { continue }
            player.volume = 0.7
            player.prepareToPlay()
            players[effect] = player
        }
    }
}
