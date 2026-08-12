/// What an altar offers. Both are pure gain — the cost is the opportunity,
/// since taking one means not taking the other.
public enum AltarChoice: String, CaseIterable, Sendable {
    case mend
    case gift

    public var title: String {
        switch self {
        case .mend: "Mend"
        case .gift: "Remember"
        }
    }

    public var detail: String {
        switch self {
        case .mend: "Restore 40% of your maximum health."
        case .gift: "Take another upgrade."
        }
    }
}

/// What a merchant sells. Everything is paid for in health — the dungeon
/// deals in one currency only.
public enum MerchantOffer: String, CaseIterable, Sendable {
    case power
    case swiftness
    case leave

    public var title: String {
        switch self {
        case .power: "Sharpen"
        case .swiftness: "Quicken"
        case .leave: "Walk away"
        }
    }

    public var detail: String {
        switch self {
        case .power: "+3 ATK, permanently. Costs 12 max HP."
        case .swiftness: "+4 SPD, permanently. Costs 10 max HP."
        case .leave: "Keep what you have."
        }
    }
    
    /// What you get. The price is rendered separately so it reads as a
        /// number to weigh, not as part of the description.
    public var gain: String {
            switch self {
            case .power: "+3 ATK, permanently."
            case .swiftness: "+4 SPD, permanently."
            case .leave: "Keep what you have."
            }
        }

    public var healthCost: Int {
            switch self {
            case .power: 12
            case .swiftness: 10
            case .leave: 0
            }
        }
}

/// Drives one run. Unlike RunSimulator it does not play the game — it holds
/// position and hands battles to the presentation layer, which reports back.
public struct RunController {

    /// A purchase may never leave Neo below this maximum health.
    public static let minimumMaxHP = 15

    public private(set) var run: RunState

    /// Upgrade choices currently on offer after a level up.
    public private(set) var pendingOffer: [Upgrade] = []

    public let pool: [Upgrade]

    public enum Phase: Equatable {
        case choosingDoor
        case inBattle
        case choosingUpgrade
        case atAltar
        case atMerchant
        case atRift
        case ended(escaped: Bool)
    }

    public private(set) var phase: Phase = .choosingDoor

    public init(seed: UInt64, meta: MetaState = MetaState()) {
            self.run = RunState(seed: seed, meta: meta)
            self.pool = meta.pool
            self.run.openDoors()
        }

    // MARK: - Door

    /// Builds whatever waits behind a door. Altars and merchants produce no
    /// combatants; the caller checks `phase` after calling this.
    public mutating func enter(_ door: Door) -> [Combatant] {
        switch door.kind {

        case .altar:
            phase = .atAltar
            return []

        case .merchant:
            phase = .atMerchant
            return []

        case .battle, .elite:
            phase = .inBattle
            return EnemyCatalog.encounter(
                depth: run.depth, rng: &run.rng, isElite: door.kind == .elite
            )
        }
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

        // Elites pay in quality as well as quantity: four cards instead of
        // three, and the rarity gates drop by two levels for this draw only.
        pendingOffer = UpgradeDraw.draw(
            from: pool,
            owned: run.owned,
            level: wasElite ? run.level + 2 : run.level,
            count: wasElite ? 4 : UpgradeDraw.optionCount,
            rng: &run.rng
        )

        if wasElite { run.shards += RunState.eliteShardBonus }

        phase = pendingOffer.isEmpty ? afterUpgrade() : .choosingUpgrade
    }

    // MARK: - Altar

    public mutating func resolveAltar(_ choice: AltarChoice) {
        switch choice {

        case .mend:
            run.neo.heal(run.neo.maxHP * 2 / 5)
            phase = afterUpgrade()

        case .gift:
            pendingOffer = UpgradeDraw.draw(
                from: pool, owned: run.owned, level: run.level, rng: &run.rng
            )
            phase = pendingOffer.isEmpty ? afterUpgrade() : .choosingUpgrade
        }
    }

    // MARK: - Merchant

    /// Trades permanent max HP for a permanent stat. Refused if the price
    /// would leave Neo too fragile to continue.
    public mutating func buy(_ offer: MerchantOffer) {
        defer { phase = afterUpgrade() }

        guard offer != .leave, canAfford(offer) else { return }

        run.neo.adjustMaxHP(by: -offer.healthCost)

        switch offer {
        case .power: run.neo.attack += 3
        case .swiftness: run.neo.speed += 4
        case .leave: break
        }
    }

    public func canAfford(_ offer: MerchantOffer) -> Bool {
        offer == .leave || run.neo.maxHP - offer.healthCost >= Self.minimumMaxHP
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
