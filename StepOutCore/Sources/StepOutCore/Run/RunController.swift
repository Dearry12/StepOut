/// Drives one run. Unlike RunSimulator it does not play the game — it holds
/// position and hands battles to the presentation layer, which reports back.
public struct RunController {

    public private(set) var run: RunState

    /// Upgrade choices currently on offer after a level up.
    public private(set) var pendingOffer: [Upgrade] = []

    public let pool: [Upgrade]

    public enum Phase: Equatable {
        case choosingDoor
        case inBattle
        case choosingUpgrade
        case atRift
        case ended(escaped: Bool)
    }

    public private(set) var phase: Phase = .choosingDoor

    public init(seed: UInt64, pool: [Upgrade] = UpgradeCatalog.starting) {
        self.run = RunState(seed: seed)
        self.pool = pool
        self.run.openDoors()
    }

    // MARK: - Door

    /// Builds the encounter behind a door. Non-combat rooms are not yet
    /// implemented and fall through to a normal battle.
    public mutating func enter(_ door: Door) -> [Combatant] {
        phase = .inBattle
        let isElite = door.kind == .elite
        return EnemyCatalog.encounter(depth: run.depth, rng: &run.rng, isElite: isElite)
    }

    // MARK: - Battle outcome

    /// Called by the scene once a battle resolves. `neo` carries HP forward.
    public mutating func resolveBattle(victory: Bool, neo: Combatant, wasElite: Bool) {
        run.neo = neo

        guard victory else {
            phase = .ended(escaped: false)
            return
        }

        run.levelUp(times: wasElite ? 2 : 1)

        pendingOffer = UpgradeDraw.draw(
            from: pool, owned: run.owned, level: run.level, rng: &run.rng
        )

        phase = pendingOffer.isEmpty ? afterUpgrade() : .choosingUpgrade
    }

    // MARK: - Upgrade

    public mutating func take(_ upgrade: Upgrade) {
        run.acquire(upgrade)
        pendingOffer = []
        phase = afterUpgrade()
    }

    public mutating func skipUpgrade() {
        pendingOffer = []
        phase = afterUpgrade()
    }

    private mutating func afterUpgrade() -> Phase {
        run.ascend()

        if run.depth <= 0 {
            return .ended(escaped: true)
        }
        if run.isRiftOffered {
            return .atRift
        }

        run.openDoors()
        return .choosingDoor
    }

    // MARK: - Rift

    public mutating func takeRift() {
        phase = .ended(escaped: false)
    }

    public mutating func declineRift() {
        run.openDoors()
        phase = .choosingDoor
    }

    /// Final shard payout for however the run ended.
    public func payout(ending: RunState.Ending) -> Int {
        run.shardsAwarded(for: ending)
    }
}
