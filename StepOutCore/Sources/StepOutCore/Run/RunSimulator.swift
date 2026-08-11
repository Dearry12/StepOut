/// Plays one complete run from Depth 12 to Depth 0.
public enum RunSimulator {

    public struct Result {
        public let escaped: Bool
        public let depthReached: Int
        public let level: Int
        public let shards: Int
        public let ownedIDs: [String]
    }

    /// `preferredPath` lets the harness force a build so each path can be
    /// measured separately.
    public static func run(
        seed: UInt64,
        preferredPath: UpgradePath? = nil,
        pool: [Upgrade] = UpgradeCatalog.starting
    ) -> Result {

        var run = RunState(seed: seed)

        while run.depth > 0 {
            let enemies = EnemyCatalog.encounter(depth: run.depth, rng: &run.rng)

            let outcome = BattleSimulator.fight(
                neo: &run.neo,
                enemies: enemies,
                modifiers: run.modifiers,
                rng: &run.rng
            )

            guard outcome == .victory else { break }

            run.levelUp()

            let offer = UpgradeDraw.draw(
                from: pool, owned: run.owned, level: run.level, rng: &run.rng
            )
            if let choice = choose(from: offer, preferring: preferredPath) {
                run.acquire(choice)
            }

            // A small recovery between fights stands in for altars and
            // merchants, which do not exist yet.
            run.neo.heal(run.neo.maxHP / 5)
            run.ascend()
        }

        return Result(
            escaped: run.isEscaped,
            depthReached: run.depth,
            level: run.level,
            shards: run.shards,
            ownedIDs: run.owned.map(\.id)
        )
    }

    private static func choose(
        from offer: [Upgrade], preferring path: UpgradePath?
    ) -> Upgrade? {
        guard let path else { return offer.first }
        return offer.first { $0.path == path } ?? offer.first
    }
}
