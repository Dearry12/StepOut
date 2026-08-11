import Testing
@testable import StepOutCore

private func hero(attack: Int = 10, hp: Int = 100, currentHP: Int? = nil) -> Combatant {
    var c = Combatant(
        id: CombatantID(1), name: "Neo", side: .player,
        maxHP: hp, attack: attack, defense: 0, speed: 10
    )
    if let currentHP { c.takeDamage(hp - currentHP) }
    return c
}

private func dummy(defense: Int = 0, hp: Int = 500) -> Combatant {
    Combatant(
        id: CombatantID(2), name: "Sludge", side: .enemy,
        maxHP: hp, attack: 5, defense: defense, speed: 8
    )
}

@Test func baseAttackUsesAttackStat() {
    let ctx = DamageContext(source: hero(attack: 10), target: dummy())
    #expect(DamagePipeline.resolve(ctx, modifiers: []) == [10])
}

@Test func defenseSubtractsFlatly() {
    let ctx = DamageContext(source: hero(attack: 10), target: dummy(defense: 4))
    #expect(DamagePipeline.resolve(ctx, modifiers: []) == [6])
}

@Test func damageNeverDropsBelowOne() {
    let ctx = DamageContext(source: hero(attack: 3), target: dummy(defense: 99))
    #expect(DamagePipeline.resolve(ctx, modifiers: []) == [1])
}

@Test func flatBonusIsAmplifiedByMultipliers() {
    // (10 + 5) * 1.5 = 22.5 -> 23
    let ctx = DamageContext(source: hero(attack: 10, hp: 100, currentHP: 20), target: dummy())
    let result = DamagePipeline.resolve(ctx, modifiers: [
        FlatDamageModifier(name: "Whetstone", amount: 5),
        LowHealthModifier()
    ])
    #expect(result == [23])
}

@Test func postFlatBonusIsNotAmplified() {
    // 10 * 1.5 + 5 = 20 — compare against the 23 above.
    let ctx = DamageContext(source: hero(attack: 10, hp: 100, currentHP: 20), target: dummy())
    let result = DamagePipeline.resolve(ctx, modifiers: [
        PostFlatModifier(name: "Cadence", amount: 5),
        LowHealthModifier()
    ])
    #expect(result == [20])
}

@Test func lowHealthModifierDoesNothingAboveThreshold() {
    let ctx = DamageContext(source: hero(attack: 10, hp: 100, currentHP: 90), target: dummy())
    #expect(DamagePipeline.resolve(ctx, modifiers: [LowHealthModifier()]) == [10])
}

@Test func furyScalesWithMissingHealth() {
    // 40 HP missing -> +4 ATK
    let ctx = DamageContext(source: hero(attack: 10, hp: 100, currentHP: 60), target: dummy())
    #expect(DamagePipeline.resolve(ctx, modifiers: [MissingHealthModifier()]) == [14])
}

@Test func flurryProducesSeparateHits() {
    // 10 * 0.6 = 6, twice
    let ctx = DamageContext(source: hero(attack: 10), target: dummy())
    #expect(DamagePipeline.resolve(ctx, modifiers: [MultiHitModifier()]) == [6, 6])
}

@Test func flurryAppliesDefensePerHit() {
    // Multi-hit is deliberately weak into armour — this is the trade-off.
    let ctx = DamageContext(source: hero(attack: 10), target: dummy(defense: 4))
    #expect(DamagePipeline.resolve(ctx, modifiers: [MultiHitModifier()]) == [2, 2])
}

@Test func ironhideReducesDamage() {
    let ctx = DamageContext(source: hero(attack: 10), target: dummy())
    let result = DamagePipeline.resolve(ctx, modifiers: [
        PenaltyModifier(name: "Ironhide", reduction: 0.4)
    ])
    #expect(result == [6])
}

@Test func modifierOrderDoesNotDependOnArrayOrder() {
    let ctx = DamageContext(source: hero(attack: 10, hp: 100, currentHP: 20), target: dummy())
    let mods: [DamageModifier] = [
        LowHealthModifier(),
        FlatDamageModifier(name: "Whetstone", amount: 5),
        PostFlatModifier(name: "Cadence", amount: 5)
    ]
    let reversed: [DamageModifier] = [
        PostFlatModifier(name: "Cadence", amount: 5),
        FlatDamageModifier(name: "Whetstone", amount: 5),
        LowHealthModifier()
    ]
    #expect(DamagePipeline.resolve(ctx, modifiers: mods)
            == DamagePipeline.resolve(ctx, modifiers: reversed))
}

@Test func skillMultiplierScalesTheAction() {
    let ctx = DamageContext(source: hero(attack: 10), target: dummy(), skillMultiplier: 2.0)
    #expect(DamagePipeline.resolve(ctx, modifiers: []) == [20])
}
