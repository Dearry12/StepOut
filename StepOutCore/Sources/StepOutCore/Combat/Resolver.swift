/// The single entry point for advancing a battle.
///
/// `resolve` is pure: same state plus same action always yields the same
/// result. Every random draw goes through the state's own RNG, so an entire
/// battle can be replayed exactly from a seed.
public enum Resolver {

    public static let guardReduction = 0.6
    public static let guardMeterBonus = 10

    /// Advances the clock and reports whose turn it is.
    /// Call this, then feed the chosen action back into `apply`.
    public static func nextTurn(
        _ state: BattleState
    ) -> (state: BattleState, actor: CombatantID?, events: [BattleEvent]) {

        var newState = state
        guard !newState.isOver else {
            return (newState, nil, [.battleEnded(victory: newState.playerWon)])
        }

        guard let actor = TurnScheduler.advance(&newState.combatants) else {
            return (newState, nil, [])
        }

        var events: [BattleEvent] = []

        // A guard lasts exactly until its owner's next turn.
        if newState.guarding.remove(actor) != nil {
            events.append(.guardExpired(id: actor))
        }
        
        events += EnemyAI.preAction(for: actor, in: &newState)

        events.append(.turnStarted(id: actor))
        return (newState, actor, events)
    }

    /// Applies one action taken by `actor`.
    public static func apply(
        _ action: BattleAction,
        by actor: CombatantID,
        to state: BattleState
    ) -> (state: BattleState, events: [BattleEvent]) {

        var newState = state
        var events: [BattleEvent] = []
        newState.lastActor = actor

        switch action {
        case .guardSelf:
            newState.guarding.insert(actor)
            if let index = newState.index(of: actor) {
                newState.combatants[index].turnMeter += guardMeterBonus
            }
            events.append(.guarding(id: actor))

        case .attack(let targetID):
            events += performAttack(from: actor, to: targetID, in: &newState)
        }

        if newState.isOver {
            events.append(.battleEnded(victory: newState.playerWon))
        }

        return (newState, events)
    }

    // MARK: - Private

    private static func performAttack(
        from sourceID: CombatantID,
        to targetID: CombatantID,
        in state: inout BattleState
    ) -> [BattleEvent] {

        guard
            let source = state.combatant(sourceID),
            let target = state.combatant(targetID),
            target.isAlive
        else { return [] }

        var events: [BattleEvent] = [.attacked(source: sourceID, target: targetID)]

        let modifiers = source.side == .player
                    ? state.playerModifiers
                    : EnemyAI.modifiers(for: sourceID, in: state)
        let context = DamageContext(source: source, target: target)
        let hits = DamagePipeline.resolve(context, modifiers: modifiers)

        let isGuarding = state.guarding.contains(targetID)

        for hit in hits {
            guard let index = state.index(of: targetID),
                  state.combatants[index].isAlive else { break }

            let reduced = isGuarding
                ? max(1, Int((Double(hit) * (1.0 - guardReduction)).rounded()))
                : hit

            // takeDamage reports what actually landed, not what was asked
            // for — so the floating number never lies about an overkill.
            let dealt = state.combatants[index].takeDamage(reduced)
            events.append(.damaged(id: targetID, amount: dealt))

            if !state.combatants[index].isAlive {
                events.append(.died(id: targetID))
                break
            }
        }

        return events
    }
}
