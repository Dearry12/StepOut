/// Draws the three cards offered on level up.
public enum UpgradeDraw {

    public static let optionCount = 3

    /// Extra weight given to a path the player has already committed to,
    /// so runs converge on an identity instead of staying a grab bag.
    public static let affinityThreshold = 3
    public static let affinityBonus = 0.15

    public static func draw(
        from pool: [Upgrade],
        owned: [Upgrade],
        level: Int,
        count: Int = optionCount,
        rng: inout SeededRNG
    ) -> [Upgrade] {

        let ownedIDs = Set(owned.map(\.id))

        var candidates = pool.filter {
            !ownedIDs.contains($0.id) && level >= $0.rarity.minimumLevel
        }

        var pathCounts: [UpgradePath: Int] = [:]
        for upgrade in owned {
            pathCounts[upgrade.path, default: 0] += 1
        }

        var drawn: [Upgrade] = []

        while drawn.count < count, !candidates.isEmpty {
            let weighted = candidates.map { upgrade -> (value: Upgrade, weight: Int) in
                var weight = Double(upgrade.rarity.weight)
                if let owned = pathCounts[upgrade.path], owned >= affinityThreshold {
                    weight *= (1.0 + affinityBonus)
                }
                return (upgrade, max(1, Int(weight.rounded())))
            }

            guard let picked = rng.weightedPick(weighted) else { break }
            drawn.append(picked)
            candidates.removeAll { $0.id == picked.id }
        }

        return drawn
    }
}
