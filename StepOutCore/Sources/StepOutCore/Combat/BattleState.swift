/// A complete battle, as a value. Copyable, comparable, testable.
public struct BattleState {

    public var combatants: [Combatant]

    /// IDs currently guarding. Cleared when that combatant next acts.
    public var guarding: Set<CombatantID>

    /// Modifiers the player currently owns. Enemies use none for now.
    public var playerModifiers: [DamageModifier]

    public var rng: SeededRNG
    
    /// Who acted most recently. Used by the opportunist behaviour.
        public var lastActor: CombatantID?

        /// Damage of the most recent hit landed on each combatant.
        /// Used by the reader behaviour.
        public var lastDamageTaken: [CombatantID: Int] = [:]

        /// Next free id for summoned combatants.
        public var nextSummonID: Int = 900

    public var isOver: Bool {
        !anyAlive(on: .player) || !anyAlive(on: .enemy)
    }

    public var playerWon: Bool {
        anyAlive(on: .player) && !anyAlive(on: .enemy)
    }

    public init(
        combatants: [Combatant],
        guarding: Set<CombatantID> = [],
        playerModifiers: [DamageModifier] = [],
        rng: SeededRNG
    ) {
        self.combatants = combatants
        self.guarding = guarding
        self.playerModifiers = playerModifiers
        self.rng = rng
    }

    public func combatant(_ id: CombatantID) -> Combatant? {
        combatants.first { $0.id == id }
    }

    public func index(of id: CombatantID) -> Int? {
        combatants.firstIndex { $0.id == id }
    }

    public func living(on side: Side) -> [Combatant] {
        combatants.filter { $0.side == side && $0.isAlive }
    }

    private func anyAlive(on side: Side) -> Bool {
        combatants.contains { $0.side == side && $0.isAlive }
    }
}
