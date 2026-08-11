import Testing
@testable import StepOutCore

// MARK: - Helpers

private func neo(hp: Int = 60, attack: Int = 10, speed: Int = 10) -> Combatant {
    Combatant(id: CombatantID(1), name: "Neo", side: .player,
              maxHP: hp, attack: attack, defense: 2, speed: speed)
}

private func sludge(
    _ id: Int = 2, hp: Int = 20, attack: Int = 6, speed: Int = 8, defense: Int = 0
) -> Combatant {
    Combatant(id: CombatantID(id), name: "Sludge", side: .enemy,
              maxHP: hp, attack: attack, defense: defense, speed: speed)
}

private func state(
    _ combatants: [Combatant],
    modifiers: [DamageModifier] = [],
    seed: UInt64 = 1
) -> BattleState {
    BattleState(combatants: combatants, playerModifiers: modifiers,
                rng: SeededRNG(seed: seed))
}

// MARK: - Turn flow

@Test func nextTurnPicksTheFastestCombatant() {
    let result = Resolver.nextTurn(state([neo(speed: 20), sludge(speed: 5)]))
    #expect(result.actor == CombatantID(1))
    #expect(result.events.contains(.turnStarted(id: CombatantID(1))))
}

@Test func nextTurnReportsBattleOverWhenAllEnemiesAreDead() {
    var enemy = sludge()
    enemy.takeDamage(20)

    let result = Resolver.nextTurn(state([neo(), enemy]))

    #expect(result.actor == nil)
    #expect(result.events == [.battleEnded(victory: true)])
}

// MARK: - Attacking

@Test func attackDealsDamageMinusDefense() {
    let (after, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 10), sludge(defense: 3)])
    )

    #expect(events.contains(.damaged(id: CombatantID(2), amount: 7)))
    #expect(after.combatant(CombatantID(2))?.currentHP == 13)
}

@Test func damageEventReportsActualNotRequested() {
    // 10 damage into 4 remaining HP must report 4, so the floating
    // number on screen matches what really happened.
    var weakened = sludge(hp: 20)
    weakened.takeDamage(16)

    let (_, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 10), weakened])
    )

    #expect(events.contains(.damaged(id: CombatantID(2), amount: 4)))
}

@Test func lethalDamageEmitsDiedAndEndsBattle() {
    let (after, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 50), sludge(hp: 20)])
    )

    #expect(events.contains(.died(id: CombatantID(2))))
    #expect(events.last == .battleEnded(victory: true))
    #expect(after.playerWon)
}

@Test func attackingADeadTargetDoesNothing() {
    var corpse = sludge()
    corpse.takeDamage(20)

    let (_, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(), corpse, sludge(3)])
    )

    #expect(!events.contains(where: {
        if case .damaged = $0 { return true } else { return false }
    }))
}

// MARK: - Guarding

@Test func guardReducesIncomingDamage() {
    var guarded = state([neo(attack: 10), sludge(hp: 100)])
    guarded.guarding.insert(CombatantID(2))

    let (_, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1), to: guarded
    )

    // 10 damage at 60% reduction -> 4
    #expect(events.contains(.damaged(id: CombatantID(2), amount: 4)))
}

@Test func guardExpiresOnTheGuardersNextTurn() {
    let (afterGuard, _) = Resolver.apply(
        .guardSelf, by: CombatantID(1), to: state([neo(speed: 30), sludge(speed: 1)])
    )
    #expect(afterGuard.guarding.contains(CombatantID(1)))

    let result = Resolver.nextTurn(afterGuard)

    #expect(result.actor == CombatantID(1))
    #expect(result.events.contains(.guardExpired(id: CombatantID(1))))
    #expect(!result.state.guarding.contains(CombatantID(1)))
}

@Test func guardGrantsTurnMeter() {
    let before = state([neo()])
    let (after, _) = Resolver.apply(.guardSelf, by: CombatantID(1), to: before)

    #expect(after.combatants[0].turnMeter
            == before.combatants[0].turnMeter + Resolver.guardMeterBonus)
}

// MARK: - Modifiers reach the battle

@Test func playerModifiersAffectPlayerAttacks() {
    let plain = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 10), sludge(hp: 100)])
    ).events

    let boosted = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 10), sludge(hp: 100)],
                  modifiers: [FlatDamageModifier(name: "Whetstone", amount: 5)])
    ).events

    #expect(plain.contains(.damaged(id: CombatantID(2), amount: 10)))
    #expect(boosted.contains(.damaged(id: CombatantID(2), amount: 15)))
}

@Test func enemiesDoNotUsePlayerModifiers() {
    let (_, events) = Resolver.apply(
        .attack(target: CombatantID(1)), by: CombatantID(2),
        to: state([neo(), sludge(attack: 6)],
                  modifiers: [FlatDamageModifier(name: "Whetstone", amount: 50)])
    )

    // 6 attack - 2 defense = 4, untouched by the player's upgrade.
    #expect(events.contains(.damaged(id: CombatantID(1), amount: 4)))
}

@Test func flurryProducesMultipleDamageEvents() {
    let (_, events) = Resolver.apply(
        .attack(target: CombatantID(2)), by: CombatantID(1),
        to: state([neo(attack: 10), sludge(hp: 100)],
                  modifiers: [MultiHitModifier()])
    )

    let damageEvents = events.filter {
        if case .damaged = $0 { return true } else { return false }
    }
    #expect(damageEvents.count == 2)
}

// MARK: - Determinism

@Test func identicalInputsProduceIdenticalOutputs() {
    let setup = state([neo(), sludge(), sludge(3)], seed: 777)

    let a = Resolver.apply(.attack(target: CombatantID(2)), by: CombatantID(1), to: setup)
    let b = Resolver.apply(.attack(target: CombatantID(2)), by: CombatantID(1), to: setup)

    #expect(a.events == b.events)
    #expect(a.state.combatants.map(\.currentHP) == b.state.combatants.map(\.currentHP))
}
