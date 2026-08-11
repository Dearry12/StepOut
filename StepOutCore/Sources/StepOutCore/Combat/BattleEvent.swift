/// Everything that happened during one resolution step, in order.
///
/// This is the contract with the presentation layer: SpriteKit never asks
/// the core what happened, it replays these. Without it, logic inevitably
/// leaks into BattleScene because "the animation needs to know the order".
public enum BattleEvent: Equatable, Sendable {

    case turnStarted(id: CombatantID)
    case attacked(source: CombatantID, target: CombatantID)
    case damaged(id: CombatantID, amount: Int)
    case healed(id: CombatantID, amount: Int)
    case guarding(id: CombatantID)
    case guardExpired(id: CombatantID)
    case died(id: CombatantID)
    case battleEnded(victory: Bool)
    case buffed(id: CombatantID, source: CombatantID)
    case summoned(id: CombatantID, by: CombatantID)
    case hastened(id: CombatantID)
}

/// What a combatant chose to do on its turn.
public enum BattleAction: Equatable, Sendable {
    case attack(target: CombatantID)
    case guardSelf
}
