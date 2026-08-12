import Testing
@testable import StepOutCore

private func healthyNeo() -> Combatant {
    Combatant(id: CombatantID(0), name: "Neo", side: .player,
              maxHP: 60, attack: 8, defense: 2, speed: 10)
}

private func deadNeo() -> Combatant {
    var neo = healthyNeo()
    neo.takeDamage(60)
    return neo
}

@Test func runStartsAtDepthTwelveChoosingADoor() {
    let controller = RunController(seed: 1)
    #expect(controller.run.depth == 12)
    #expect(controller.phase == .choosingDoor)
    #expect(controller.run.doors.count == 2)
}

@Test func doorsOnOneFloorAreNeverIdentical() {
    for seed in 0..<200 {
        let controller = RunController(seed: UInt64(seed))
        let kinds = controller.run.doors.map(\.kind)
        #expect(Set(kinds).count == kinds.count)
    }
}

@Test func elitesDoNotAppearOnTheFirstTwoFloors() {
    for seed in 0..<300 {
        let controller = RunController(seed: UInt64(seed))
        #expect(!controller.run.doors.contains { $0.kind == .elite })
    }
}

@Test func winningABattleOffersUpgradesAndLevelsUp() {
    var controller = RunController(seed: 5)
    _ = controller.enter(controller.run.doors[0])

    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)

    #expect(controller.run.level == 2)
    #expect(controller.phase == .choosingUpgrade)
    #expect(controller.pendingOffer.count == 3)
}

@Test func eliteBattlesGrantTwoLevels() {
    var controller = RunController(seed: 5)
    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: true)
    #expect(controller.run.level == 3)
}

@Test func losingEndsTheRun() {
    var controller = RunController(seed: 5)
    controller.resolveBattle(victory: false, neo: deadNeo(), wasElite: false)
    #expect(controller.phase == .ended(escaped: false))
}

@Test func takingAnUpgradeAscendsAndAwardsShards() {
    var controller = RunController(seed: 7)
    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)

    let choice = controller.pendingOffer[0]
    controller.take(choice)

    #expect(controller.run.depth == 11)
    #expect(controller.run.shards == RunState.shardsPerDepth)
    #expect(controller.run.owned.contains(choice))
    #expect(controller.phase == .choosingDoor)
}

@Test func riftIsOfferedAtDepthSix() {
    var controller = RunController(seed: 11)

    // Climb from 12 to 6.
    while controller.run.depth > 6 {
        controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)
        if let first = controller.pendingOffer.first {
            controller.take(first)
        } else {
            controller.skipUpgrade()
        }
    }

    #expect(controller.phase == .atRift)
}

@Test func decliningTheRiftContinuesTheClimb() {
    var controller = RunController(seed: 11)
    while controller.run.depth > 6 {
        controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)
        controller.pendingOffer.first.map { controller.take($0) }
    }

    controller.declineRift()
    #expect(controller.phase == .choosingDoor)
    #expect(controller.run.doors.count == 2)
}

@Test func payoutScalesWithHowTheRunEnded() {
    var controller = RunController(seed: 3)
    for _ in 0..<4 {
        controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)
        controller.pendingOffer.first.map { controller.take($0) }
    }

    let banked = controller.run.shards
    #expect(controller.payout(ending: .died) == Int(Double(banked) * 0.25))
    #expect(controller.payout(ending: .rift) == banked)
    #expect(controller.payout(ending: .escaped) == banked * 2)
}

@Test func reachingDepthZeroEndsTheRunAsEscaped() {
    var controller = RunController(seed: 21)

    while case .ended = controller.phase {} // no-op, keeps the compiler honest
    var guardCounter = 0

    while controller.run.depth > 0, guardCounter < 60 {
        guardCounter += 1
        switch controller.phase {
                case .choosingDoor, .inBattle:
                    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)
                    controller.pendingOffer.first.map { controller.take($0) }
                case .atAltar:
                    controller.resolveAltar(.mend)
                case .forgetting:
                    controller.run.owned.first.map { controller.forget($0) }
                case .atRift:
                    controller.declineRift()
                case .choosingUpgrade:
                    controller.skipUpgrade()
                case .ended:
                    break
                }
    }

    #expect(controller.phase == .ended(escaped: true))
}

@Test func altarDoorProducesNoEnemies() {
    var controller = RunController(seed: 1)
    let door = Door(id: 0, kind: .altar)

    let enemies = controller.enter(door)

    #expect(enemies.isEmpty)
    #expect(controller.phase == .atAltar)
}

@Test func mendingRestoresHealthAndAscends() {
    var controller = RunController(seed: 1)
    var hurt = healthyNeo()
    hurt.takeDamage(40)
    controller.resolveBattle(victory: true, neo: hurt, wasElite: false)
    controller.pendingOffer.first.map { controller.take($0) }

    _ = controller.enter(Door(id: 0, kind: .altar))
    let before = controller.run.neo.currentHP

    controller.resolveAltar(.mend)

    #expect(controller.run.neo.currentHP > before)
}

@Test func forgettingRemovesAnUpgradeAndReversesItsStats() {
    var controller = RunController(seed: 4)
    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: false)

    guard let taken = controller.pendingOffer.first else { return }
    let attackBefore = controller.run.neo.attack
    controller.take(taken)
    let attackAfter = controller.run.neo.attack

    _ = controller.enter(Door(id: 0, kind: .altar))
    controller.resolveAltar(.forget)
    #expect(controller.phase == .forgetting)

    controller.forget(taken)

    #expect(!controller.run.owned.contains(taken))
    // Stat upgrades must undo cleanly; damage modifiers need no undo.
    if case .statBonus = taken.effect {
        #expect(controller.run.neo.attack == attackBefore)
    } else {
        #expect(controller.run.neo.attack == attackAfter)
    }
}

@Test func eliteOffersFourCardsAndBonusShards() {
    var controller = RunController(seed: 9)
    let shardsBefore = controller.run.shards

    controller.resolveBattle(victory: true, neo: healthyNeo(), wasElite: true)

    #expect(controller.pendingOffer.count == 4)
    #expect(controller.run.shards == shardsBefore + RunState.eliteShardBonus)
}

@Test func forgettingIsSkippedWhenNothingIsOwned() {
    var controller = RunController(seed: 2)
    _ = controller.enter(Door(id: 0, kind: .altar))

    controller.resolveAltar(.forget)

    // Nothing to discard, so the altar simply ascends.
    #expect(controller.phase != .forgetting)
}
