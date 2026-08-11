import Testing
@testable import StepOutCore

private func hero() -> Combatant {
    Combatant(id: CombatantID(0), name: "Neo", side: .player,
              maxHP: 100, attack: 10, defense: 2, speed: 10)
}

private func foe(
    _ id: Int, behavior: EnemyBehavior, hp: Int = 50, speed: Int = 8, defense: Int = 0
) -> Combatant {
    Combatant(id: CombatantID(id), name: behavior.rawValue, side: .enemy,
              maxHP: hp, attack: 6, defense: defense, speed: speed,
              behavior: behavior)
}

private func state(_ c: [Combatant]) -> BattleState {
    BattleState(combatants: c, rng: SeededRNG(seed: 1))
}

@Test func wardenBuffsAlliesAndNeverAttacks() {
    var s = state([hero(), foe(1, behavior: .warden), foe(2, behavior: .plain)])

    let events = EnemyAI.preAction(for: CombatantID(1), in: &s)

    #expect(events.contains(.buffed(id: CombatantID(2), source: CombatantID(1))))
    #expect(s.combatant(CombatantID(2))?.defense == EnemyAI.wardenDefenseBonus)
    #expect(EnemyAI.decide(for: CombatantID(1), in: s) == .guardSelf)
}

@Test func wardenDoesNotBuffItself() {
    var s = state([hero(), foe(1, behavior: .warden, defense: 4)])
    _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    #expect(s.combatant(CombatantID(1))?.defense == 4)
}

@Test func summonerSpawnsOnSchedule() {
    var s = state([hero(), foe(1, behavior: .summoner, hp: 60)])

    for _ in 0..<(EnemyAI.summonInterval - 1) {
        _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    }
    #expect(s.combatants.count == 2)

    let events = EnemyAI.preAction(for: CombatantID(1), in: &s)
    #expect(s.combatants.count == 3)
    #expect(events.contains(where: {
        if case .summoned = $0 { return true } else { return false }
    }))
}

@Test func summonerRespectsItsCap() {
    var s = state([hero(), foe(1, behavior: .summoner)])

    for _ in 0..<(EnemyAI.summonInterval * 5) {
        _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    }

    #expect(s.combatants.count == 2 + EnemyAI.summonCap)
}

@Test func franticGainsSpeedOnceWhenHalfDead() {
    var s = state([hero(), foe(1, behavior: .frantic, hp: 50, speed: 11)])
    s.combatants[1].takeDamage(30)

    _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    #expect(s.combatant(CombatantID(1))?.speed == 11 + EnemyAI.franticSpeedBonus)

    // Must not stack on later turns.
    _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    #expect(s.combatant(CombatantID(1))?.speed == 11 + EnemyAI.franticSpeedBonus)
}

@Test func franticStaysCalmAboveHalfHealth() {
    var s = state([hero(), foe(1, behavior: .frantic, hp: 50, speed: 11)])
    s.combatants[1].takeDamage(10)

    _ = EnemyAI.preAction(for: CombatantID(1), in: &s)
    #expect(s.combatant(CombatantID(1))?.speed == 11)
}

@Test func opportunistChasesTheLastActor() {
    var s = state([hero(), foe(1, behavior: .opportunist)])
    s.lastActor = CombatantID(0)

    #expect(EnemyAI.decide(for: CombatantID(1), in: s)
            == .attack(target: CombatantID(0)))
}

@Test func readerHitsHarderAfterTakingDamage() {
    var s = state([hero(), foe(1, behavior: .reader)])

    #expect(EnemyAI.modifiers(for: CombatantID(1), in: s).isEmpty)

    s.lastDamageTaken[CombatantID(1)] = 20
    #expect(EnemyAI.modifiers(for: CombatantID(1), in: s).count == 1)
}

@Test func readerBonusIsCapped() {
    var s = state([hero(), foe(1, behavior: .reader)])
    s.lastDamageTaken[CombatantID(1)] = 500

    let mods = EnemyAI.modifiers(for: CombatantID(1), in: s)
    guard let flat = mods.first as? FlatDamageModifier else {
        Issue.record("expected a flat modifier")
        return
    }
    #expect(flat.amount == 12)
}

@Test func plainEnemyTargetsTheWeakestHero() {
    let s = state([hero(), foe(1, behavior: .plain)])
    #expect(EnemyAI.decide(for: CombatantID(1), in: s)
            == .attack(target: CombatantID(0)))
}
