/// One attempt at the climb, from Depth 12 to Depth 0.
public struct RunState {

    public static let startingDepth = 12
    public static let shardsPerDepth = 15

    public var depth: Int
    public var level: Int
    public var owned: [Upgrade]
    public var shards: Int
    public var neo: Combatant
    public var rng: SeededRNG

    public var isEscaped: Bool { depth <= 0 }
    public var isDead: Bool { !neo.isAlive }

    /// Damage rules contributed by owned upgrades, rebuilt on demand so
    /// they always reflect the current set.
    public var modifiers: [DamageModifier] {
        owned.compactMap { upgrade in
            if case .damageModifier(let make) = upgrade.effect { return make() }
            return nil
        }
    }

    public init(seed: UInt64) {
        self.depth = Self.startingDepth
        self.level = 1
        self.owned = []
        self.shards = 0
        self.rng = SeededRNG(seed: seed)
        self.neo = Combatant(
            id: CombatantID(0), name: "Neo", side: .player,
            maxHP: 60, attack: 8, defense: 2, speed: 10
        )
    }

    /// Adds an upgrade and applies its immediate stat effect.
    public mutating func acquire(_ upgrade: Upgrade) {
        owned.append(upgrade)
        if case .statBonus(let hp, let atk, let def, let spd) = upgrade.effect {
            if hp != 0 { neo.adjustMaxHP(by: hp) }
            neo.attack = max(1, neo.attack + atk)
            neo.defense = max(0, neo.defense + def)
            neo.speed = max(1, neo.speed + spd)
        }
    }

    /// Level up grants the small automatic bump. The upgrade choice is
    /// applied separately via `acquire`.
    public mutating func levelUp(times: Int = 1) {
            for _ in 0..<times {
                level += 1
                neo.adjustMaxHP(by: 6)
                neo.attack += 1
            }
        }

    public mutating func ascend() {
        depth -= 1
        shards += Self.shardsPerDepth
    }
}
