/// Decides what an enemy does on its turn.
///
/// Behaviours live here rather than inside Resolver so the resolver stays a
/// pure state machine: it applies actions, it does not choose them.
public enum EnemyAI {

    public static let summonInterval = 3
    public static let summonCap = 2
    public static let wardenDefenseBonus = 3
    public static let franticSpeedBonus = 6

    /// Extra effects some enemies apply before acting. Returns the events
    /// produced and mutates state directly, because these are not attacks.
    public static func preAction(
        for actorID: CombatantID,
        in state: inout BattleState
    ) -> [BattleEvent] {

        guard let index = state.index(of: actorID),
              state.combatants[index].side == .enemy else { return [] }

        switch state.combatants[index].behavior {

        case .warden:
            var events: [BattleEvent] = []
            for i in state.combatants.indices
            where state.combatants[i].side == .enemy
               && state.combatants[i].id != actorID
               && state.combatants[i].isAlive {
                state.combatants[i].defense += wardenDefenseBonus
                events.append(.buffed(id: state.combatants[i].id,
                                      source: actorID))
            }
            return events

        case .summoner:
            state.combatants[index].behaviorCounter += 1
            guard state.combatants[index].behaviorCounter % summonInterval == 0,
                  summonCount(in: state) < summonCap else { return [] }

            let parent = state.combatants[index]
            var spawn = Combatant(
                id: CombatantID(state.nextSummonID),
                name: "Spawn",
                side: .enemy,
                maxHP: max(1, parent.maxHP / 3),
                attack: max(1, parent.attack / 2),
                defense: 0,
                speed: 9
            )
            spawn.behaviorCounter = -1   // marks it as summoned
            state.nextSummonID += 1
            state.combatants.append(spawn)
            return [.summoned(id: spawn.id, by: actorID)]

        case .frantic:
            guard !state.combatants[index].behaviorTriggered,
                  state.combatants[index].currentHP * 2
                    <= state.combatants[index].maxHP else { return [] }
            state.combatants[index].behaviorTriggered = true
            state.combatants[index].speed += franticSpeedBonus
            return [.hastened(id: actorID)]

        default:
            return []
        }
    }

    /// The action itself.
    public static func decide(
        for actorID: CombatantID,
        in state: BattleState
    ) -> BattleAction {

        guard let me = state.combatant(actorID) else { return .guardSelf }

        // Warden supports; it never strikes.
        if me.behavior == .warden { return .guardSelf }

        let heroes = state.living(on: .player)
        guard !heroes.isEmpty else { return .guardSelf }

        switch me.behavior {

        case .opportunist:
            if let last = state.lastActor,
               let target = heroes.first(where: { $0.id == last }) {
                return .attack(target: target.id)
            }

        default:
            break
        }

        let target = heroes.min { $0.currentHP < $1.currentHP } ?? heroes[0]
        return .attack(target: target.id)
    }

    /// Reader hits harder if it was hit hard. Contributed as a modifier so
    /// it flows through the same pipeline as everything else.
    public static func modifiers(
        for actorID: CombatantID,
        in state: BattleState
    ) -> [DamageModifier] {

        guard let me = state.combatant(actorID), me.behavior == .reader,
              let received = state.lastDamageTaken[actorID], received > 0
        else { return [] }

        // Half of what it absorbed, capped so a critical build cannot
        // hand the Reader a lethal counter.
        return [FlatDamageModifier(name: "Reader", amount: min(received / 2, 12))]
    }

    private static func summonCount(in state: BattleState) -> Int {
        state.combatants.filter { $0.behaviorCounter == -1 }.count
    }
}
