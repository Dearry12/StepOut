import Testing
@testable import StepOutCore

private func upgrade(
    _ id: String,
    path: UpgradePath = .neutral,
    rarity: UpgradeRarity = .common
) -> Upgrade {
    Upgrade(id: id, name: id, detail: "", path: path, rarity: rarity,
            effect: .statBonus(maxHP: 1), unlockedByDefault: true)
}

@Test func drawReturnsRequestedCount() {
    var rng = SeededRNG(seed: 1)
    let result = UpgradeDraw.draw(
        from: (1...10).map { upgrade("u\($0)") },
        owned: [], level: 1, rng: &rng
    )
    #expect(result.count == 3)
}

@Test func drawNeverRepeatsWithinOneOffer() {
    var rng = SeededRNG(seed: 5)
    let result = UpgradeDraw.draw(
        from: (1...10).map { upgrade("u\($0)") },
        owned: [], level: 1, rng: &rng
    )
    #expect(Set(result.map(\.id)).count == result.count)
}

@Test func drawExcludesAlreadyOwnedUpgrades() {
    var rng = SeededRNG(seed: 3)
    let pool = (1...5).map { upgrade("u\($0)") }
    let owned = [pool[0], pool[1]]

    let result = UpgradeDraw.draw(from: pool, owned: owned, level: 1, rng: &rng)

    #expect(!result.contains(where: { $0.id == "u1" || $0.id == "u2" }))
}

@Test func rareUpgradesAreHiddenBeforeLevelThree() {
    var rng = SeededRNG(seed: 9)
    let pool = [
        upgrade("common1"),
        upgrade("rare1", rarity: .rare),
        upgrade("legendary1", rarity: .legendary)
    ]

    let result = UpgradeDraw.draw(from: pool, owned: [], level: 1, count: 3, rng: &rng)

    #expect(result.map(\.id) == ["common1"])
}

@Test func legendaryUpgradesAppearFromLevelFive() {
    var rng = SeededRNG(seed: 11)
    let pool = [upgrade("legendary1", rarity: .legendary)]

    #expect(UpgradeDraw.draw(from: pool, owned: [], level: 4, rng: &rng).isEmpty)
    #expect(UpgradeDraw.draw(from: pool, owned: [], level: 5, rng: &rng).count == 1)
}

@Test func drawIsReproducibleForOneSeed() {
    let pool = (1...20).map { upgrade("u\($0)") }

    var a = SeededRNG(seed: 42)
    var b = SeededRNG(seed: 42)

    let first = UpgradeDraw.draw(from: pool, owned: [], level: 1, rng: &a)
    let second = UpgradeDraw.draw(from: pool, owned: [], level: 1, rng: &b)

    #expect(first.map(\.id) == second.map(\.id))
}

@Test func drawHandlesAPoolSmallerThanTheOfferSize() {
    var rng = SeededRNG(seed: 7)
    let result = UpgradeDraw.draw(from: [upgrade("only")], owned: [], level: 1, rng: &rng)
    #expect(result.count == 1)
}

@Test func commonsAreDrawnMoreOftenThanRares() {
    var rng = SeededRNG(seed: 99)
    let pool = [upgrade("c", rarity: .common), upgrade("r", rarity: .rare)]

    var commons = 0
    for _ in 0..<2_000 {
        if UpgradeDraw.draw(from: pool, owned: [], level: 5, count: 1, rng: &rng)
            .first?.id == "c" { commons += 1 }
    }

    // 60 vs 32 -> roughly 65%
    #expect(commons > 1_100 && commons < 1_500)
}

@Test func catalogueHasTwelveStartingUpgrades() {
    #expect(UpgradeCatalog.starting.count == 12)
}

@Test func catalogueIDsAreUnique() {
    let ids = UpgradeCatalog.all.map(\.id)
    #expect(Set(ids).count == ids.count)
}
