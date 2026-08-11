/// Stable identity for a combatant within one battle.
public struct CombatantID: Hashable, Sendable {
    public let raw: Int
    public init(_ raw: Int) { self.raw = raw }
}

public enum Side: Sendable {
    case player
    case enemy
}

/// A single participant in a battle. Pure data — no behaviour beyond
/// clamping its own HP.
public struct Combatant: Identifiable, Sendable {

    public let id: CombatantID
    public let name: String
    public let side: Side

    public private(set) var maxHP: Int
    public private(set) var currentHP: Int

    public var attack: Int
    public var defense: Int
    public var speed: Int

    /// Fills by `speed` each tick. At >= 100 this combatant acts.
    public var turnMeter: Int
    
    /// Only meaningful for enemies.
    public var behavior: EnemyBehavior = .plain

        /// Internal bookkeeping for behaviours that fire on a schedule.
    public var behaviorCounter: Int = 0

        /// Set once when a one-shot behaviour has triggered.
    public var behaviorTriggered: Bool = false

    public var isAlive: Bool { currentHP > 0 }

    public init(
        id: CombatantID,
        name: String,
        side: Side,
        maxHP: Int,
        attack: Int,
        defense: Int,
        speed: Int,
        turnMeter: Int = 0,
        behavior: EnemyBehavior = .plain,
    ) {
        self.id = id
        self.name = name
        self.side = side
        self.maxHP = maxHP
        self.currentHP = maxHP
        self.attack = attack
        self.defense = defense
        self.speed = speed
        self.turnMeter = turnMeter
        self.behavior = behavior
    }

    /// Reduces HP, never below zero. Returns the damage actually dealt.
    @discardableResult
    public mutating func takeDamage(_ amount: Int) -> Int {
        let dealt = min(max(0, amount), currentHP)
        currentHP -= dealt
        return dealt
    }

    /// Restores HP, never above maxHP. Returns the amount actually healed.
    @discardableResult
    public mutating func heal(_ amount: Int) -> Int {
        let healed = min(max(0, amount), maxHP - currentHP)
        currentHP += healed
        return healed
    }

    /// Adjusts max HP, carrying current HP along so a bonus feels immediate
    /// and a penalty cannot silently kill.
    public mutating func adjustMaxHP(by amount: Int) {
        maxHP = max(1, maxHP + amount)
        if amount > 0 { currentHP += amount }
        currentHP = min(currentHP, maxHP)
        currentHP = max(1, currentHP)
    }
}
