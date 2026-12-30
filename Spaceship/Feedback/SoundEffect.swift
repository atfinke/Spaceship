import Foundation

/// Render a compact bank of original effects once. Short pitch sweeps give
/// the hits a hard edge, with filtered grit underneath and a few loose shards.
enum SoundEffect: CaseIterable, Sendable {
    case tap, ignition, laser, chip, crack, burst, crumble, rescue, loss, record

    private var duration: Double {
        switch self {
        case .tap: return 0.046
        case .ignition: return 0.195
        case .laser: return 0.043
        case .chip, .crack: return 0.072
        case .burst: return 0.230
        case .crumble: return 0.260
        case .rescue: return 0.292
        case .loss: return 0.416
        case .record: return 0.500
        }
    }

    private func sample(at t: Double, grit: Double, air: Double) -> Double {
        // Integrate an exponential frequency sweep for a continuous phase.
        func sweep(_ from: Double, _ to: Double, _ speed: Double) -> Double {
            let phase = to * t + (from - to) * (1 - exp(-speed * t)) / speed
            return sin(2 * .pi * phase)
        }

        func shard(_ delay: Double, _ frequency: Double) -> Double {
            let age = t - delay
            guard age > 0 else { return 0 }
            let phase = 2 * .pi * age * (frequency - 1300 * age)
            let edge = 0.8 * sin(phase) + 0.29 * sin(2.131 * phase)
            return (edge + 0.39 * air) * min(1, 1300 * age) * exp(-46 * age)
        }

        switch self {
        case .tap:
            return (0.19 * sweep(970, 410, 170) + 0.09 * grit) * exp(-95 * t)
        case .ignition:
            let rush = (0.66 * grit + 0.08 * air) * min(1, 60 * t)
            let thrust = 0.19 * sweep(65, 308, 14) + 0.06 * sweep(211, 830, 7)
            return (rush + thrust) * exp(-15 * t)
        case .laser:
            return (0.046 * sweep(1410, 385, 68) + 0.012 * air) * exp(-70 * t)
        case .chip, .crack:
            let pitch = self == .chip ? 556.0 : 782.0
            let tick = 0.156 * sweep(pitch * 1.72, pitch, 210) + 0.45 * grit
            let splinter = 0.096 * sweep(pitch * 3.4, pitch * 2.2, 65) + 0.17 * air
            return tick * exp(-56 * t) + splinter * exp(-122 * t) + 0.05 * shard(0.013, pitch * 2.11)
        case .burst, .crumble, .rescue:
            let weight = self == .crumble ? 0.81 : 1.0
            let pop = (0.28 * sweep(377 * weight, 90 * weight, 50 * weight) + 0.85 * grit) * exp(-21 * t)
            let snap = (0.25 * air + 0.12 * sweep(970 * weight, 180 * weight, 72)) * exp(-71 * t)
            let chips = 0.14 * shard(0.021, 1487 * weight) + 0.098 * shard(0.050 / weight, 1013 * weight)
                + 0.066 * shard(0.090 / weight, 1965) + 0.05 * shard(0.123, 1680 * weight)
            let flash = self == .rescue ? 0.18 * sweep(400, 1630, 13) * min(1, 12 * t) * exp(-10 * t) : 0
            return pop + snap + chips + flash
        case .loss:
            let crush = (0.66 * grit + 0.20 * air) * exp(-16 * t)
            let drop = 0.29 * sweep(268, 56, 15) + 0.11 * sweep(615, 104, 11)
            return crush + drop * exp(-8 * t)
        case .record:
            let bloom = (0.11 * sweep(460, 1614, 17) + 0.07 * sweep(390, 1482, 18) + 0.18 * grit) * exp(-12 * t)
            let sparks = shard(0.046, 1345) + shard(0.101, 2118) + shard(0.133, 1672)
            let tail = 0.89 * shard(0.19, 2408) + 0.63 * shard(0.263, 1820) + 0.46 * shard(0.352, 2596)
            return bloom + 0.14 * (sparks + tail)
        }
    }

    /// Mono, 16-bit PCM. Building a WAV in memory keeps playback file-free.
    func waveData() -> Data {
        let rate: UInt32 = 24_000
        let count = Int(Double(rate) * duration)
        var seed: UInt32 = self == .crumble ? 0xaf12ca34 : 0xa79c5b81
        var grit = 0.0
        var samples = [Int16](repeating: 0, count: count)
        for frame in samples.indices {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let noise = Double(seed) / 2_147_483_648 - 1
            grit += 0.18 * (noise - grit)
            let t = Double(frame) / Double(rate)
            let value = sample(at: t, grit: grit, air: noise - grit)
            let fade = min(1, 1500 * t, Double(count - 1 - frame) / 120)
            samples[frame] = Int16(tanh(value) * fade * 32_767).littleEndian
        }

        let byteCount = UInt32(count * 2)
        var data = Data(capacity: Int(byteCount) + 44)
        func append<T: FixedWidthInteger>(_ number: T) {
            withUnsafeBytes(of: number.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        append(byteCount + 36)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)) // Format chunk size
        append(UInt16(1))  // Linear PCM
        append(UInt16(1))  // Mono
        append(rate)
        append(rate * 2)
        append(UInt16(2))  // Bytes per frame
        append(UInt16(16)) // Bits per sample
        data.append(contentsOf: "data".utf8)
        append(byteCount)
        samples.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}
