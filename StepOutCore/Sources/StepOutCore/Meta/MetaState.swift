/// Permanent progress that survives death. This is what makes shards mean
/// something and what turns the Rift into a real decision.
public struct MetaState: Codable, Equatable, Sendable {

    public var shards: Int
    public var unlockedUpgradeIDs: Set<String>
    public var provisionTier: Int

    public var runsAttempted: Int
    public var runsEscaped: Int
    public var deepestReached: Int

    public init(
        shards: Int = 0,
        unlockedUpgradeIDs: Set<String> = [],
        provisionTier: Int = 0,
        runsAttempted: Int = 0,
        runsEscaped: Int = 0,
        deepestReached: Int = RunState.startingDepth
    ) {
        self.shards = shards
        self.unlockedUpgradeIDs = unlockedUpgradeIDs
        self.provisionTier = provisionTier
        self.runsAttempted = runsAttempted
        self.runsEscaped = runsEscaped
        self.deepestReached = deepestReached
    }

    // MARK: - Pool

    /// The draw pool: everything unlocked by default, plus every Memory
    /// bought so far. This is the point of meta progression — the player
    /// buys variety, not power.
    public var pool: [Upgrade] {
        UpgradeCatalog.all.filter {
            $0.unlockedByDefault || unlockedUpgradeIDs.contains($0.id)
        }
    }

    public var lockedUpgrades: [Upgrade] {
        UpgradeCatalog.all.filter {
            !$0.unlockedByDefault && !unlockedUpgradeIDs.contains($0.id)
        }
    }

    public func cost(of upgrade: Upgrade) -> Int {
        switch upgrade.rarity {
        case .common: 60
        case .rare: 120
        case .legendary: 250
        }
    }

    public func canAfford(_ upgrade: Upgrade) -> Bool {
        shards >= cost(of: upgrade)
            && !unlockedUpgradeIDs.contains(upgrade.id)
            && !upgrade.unlockedByDefault
    }

    @discardableResult
    public mutating func unlock(_ upgrade: Upgrade) -> Bool {
        guard canAfford(upgrade) else { return false }
        shards -= cost(of: upgrade)
        unlockedUpgradeIDs.insert(upgrade.id)
        return true
    }

    // MARK: - Provisions

    /// Deliberately shallow. Provisions exist to soften early frustration,
    /// not to become the progression system.
    public static let provisions: [(cost: Int, label: String, detail: String)] = [
        (80,  "Provision I",   "+5 starting HP"),
        (150, "Provision II",  "+1 starting ATK"),
        (240, "Provision III", "+1 starting DEF"),
        (350, "Provision IV",  "+2 starting SPD")
    ]

    public var nextProvision: (cost: Int, label: String, detail: String)? {
        provisionTier < Self.provisions.count
            ? Self.provisions[provisionTier]
            : nil
    }

    public var canAffordProvision: Bool {
        guard let next = nextProvision else { return false }
        return shards >= next.cost
    }

    @discardableResult
    public mutating func buyProvision() -> Bool {
        guard let next = nextProvision, shards >= next.cost else { return false }
        shards -= next.cost
        provisionTier += 1
        return true
    }

    /// Applies every purchased provision to a fresh Neo.
    public func outfit(_ neo: inout Combatant) {
        if provisionTier >= 1 { neo.adjustMaxHP(by: 5) }
        if provisionTier >= 2 { neo.attack += 1 }
        if provisionTier >= 3 { neo.defense += 1 }
        if provisionTier >= 4 { neo.speed += 2 }
    }

    // MARK: - Recording

    public mutating func record(
        payout: Int, depthReached: Int, escaped: Bool
    ) {
        shards += payout
        runsAttempted += 1
        if escaped { runsEscaped += 1 }
        deepestReached = min(deepestReached, depthReached)
    }
}
