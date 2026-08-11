/// Deterministic pseudo-random generator (SplitMix64).
/// One seed always produces one identical sequence.
public struct SeededRNG: RandomNumberGenerator {

    private var state: UInt64

    public init(seed: UInt64) {
        // Seed 0 would degenerate the sequence, so remap it.
        self.state = (seed == 0) ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public extension SeededRNG {

    /// Random integer in a closed range.
    mutating func int(in range: ClosedRange<Int>) -> Int {
        Int.random(in: range, using: &self)
    }

    /// Picks one element. Returns nil for an empty array.
    mutating func pick<T>(_ items: [T]) -> T? {
        guard !items.isEmpty else { return nil }
        return items[int(in: 0...(items.count - 1))]
    }

    /// Picks one element using integer weights.
    /// Used by the upgrade draw (Common 60 / Rare 32 / Legendary 8).
    mutating func weightedPick<T>(_ items: [(value: T, weight: Int)]) -> T? {
        let total = items.reduce(0) { $0 + max(0, $1.weight) }
        guard total > 0 else { return nil }

        var roll = int(in: 1...total)
        for item in items {
            roll -= max(0, item.weight)
            if roll <= 0 { return item.value }
        }
        return items.last?.value
    }
}
