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
            // A real player skips a card that costs more than it gives. The
            // scripted AI must too, or the harness measures the AI's mistakes
            // rather than the design.
            let sensible = offer.filter { !isNetNegative($0) }
            let pool = sensible.isEmpty ? offer : sensible

            guard let path else { return pool.first }
            return pool.first { $0.path == path } ?? pool.first
        }

        private static func isNetNegative(_ upgrade: Upgrade) -> Bool {
            if case .statBonus(let hp, let atk, let def, let spd) = upgrade.effect {
                return hp < 0 && atk + def + spd <= 0
            }
            return false
        }
}
