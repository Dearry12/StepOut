/// Headless battle runner used by the balancing harness.
/// The AI here is deliberately simple — it exists to measure the systems,
/// not to play well.
public enum BattleSimulator {

    public static let maxTurns = 500

    public enum Outcome {
        case victory
        case defeat
        case stalemate
    }

    /// Fights one encounter. Neo is passed in and out so HP carries between
    /// battles, exactly as it will in the real run.
    public static func fight(
        neo: inout Combatant,
        enemies: [Combatant],
        modifiers: [DamageModifier],
        rng: inout SeededRNG
    ) -> Outcome {

        var fighter = neo
        fighter.turnMeter = 0

        var state = BattleState(
            combatants: [fighter] + enemies.map { var e = $0; e.turnMeter = 0; return e },
            playerModifiers: modifiers,
            rng: rng
        )

        var turns = 0

        while !state.isOver, turns < maxTurns {
            turns += 1

            let step = Resolver.nextTurn(state)
            state = step.state
            guard let actor = step.actor else { break }

            let action = decide(for: actor, in: state)
            state = Resolver.apply(action, by: actor, to: state).state
        }

        rng = state.rng
        if let updated = state.combatant(CombatantID(0)) {
            neo = updated
        }

        if turns >= maxTurns { return .stalemate }
        return state.playerWon ? .victory : .defeat
    }

    /// Attack the weakest living opponent. Guard only when badly hurt and
    /// the hit would otherwise be lethal.
    private static func decide(for actor: CombatantID, in state: BattleState) -> BattleAction {

            guard let me = state.combatant(actor) else { return .guardSelf }

            if me.side == .enemy {
                return EnemyAI.decide(for: actor, in: state)
            }

            let targets = state.living(on: .enemy)
            guard let weakest = targets.min(by: { $0.currentHP < $1.currentHP }) else {
                return .guardSelf
            }

            let incoming = targets.reduce(0) { $0 + max(1, $1.attack - me.defense) }
            if me.currentHP <= incoming, me.currentHP < me.maxHP / 4 {
                return .guardSelf
            }

            return .attack(target: weakest.id)
        }
}
