import Testing
@testable import StepOutCore

// MARK: - Helpers

private func makeCombatant(
    _ id: Int,
    speed: Int,
    hp: Int = 100,
    side: Side = .enemy
) -> Combatant {
    Combatant(
        id: CombatantID(id),
        name: "C\(id)",
        side: side,
        maxHP: hp,
        attack: 10,
        defense: 0,
        speed: speed
    )
}

/// Runs the scheduler `count` times and returns the order of actors.
private func schedule(_ combatants: [Combatant], turns count: Int) -> [Int] {
    var state = combatants
    var order: [Int] = []
    for _ in 0..<count {
        guard let id = TurnScheduler.advance(&state) else { break }
        order.append(id.raw)
    }
    return order
}

// MARK: - Tests

@Test func fasterCombatantActsFirst() {
    let order = schedule([
        makeCombatant(1, speed: 5),
        makeCombatant(2, speed: 20)
    ], turns: 1)

    #expect(order == [2])
}

@Test func doubleSpeedActsRoughlyTwiceAsOften() {
    let order = schedule([
        makeCombatant(1, speed: 10),
        makeCombatant(2, speed: 20)
    ], turns: 300)

    let slow = order.filter { $0 == 1 }.count
    let fast = order.filter { $0 == 2 }.count

    // This is the whole point of the accumulator: not merely "acts first",
    // but "acts twice as much".
    #expect(fast == slow * 2)
}

@Test func deadCombatantsAreSkipped() {
    var state = [
        makeCombatant(1, speed: 10),
        makeCombatant(2, speed: 99, hp: 10)
    ]
    state[1].takeDamage(10)

    let id = TurnScheduler.advance(&state)

    #expect(id?.raw == 1)
}

@Test func returnsNilWhenNobodyIsAlive() {
    var state = [makeCombatant(1, speed: 10, hp: 5)]
    state[0].takeDamage(5)

    #expect(TurnScheduler.advance(&state) == nil)
}

@Test func returnsNilWhenNobodyCanMove() {
    var state = [makeCombatant(1, speed: 0)]

    // Must not hang forever accumulating zero.
    #expect(TurnScheduler.advance(&state) == nil)
}

@Test func overflowCarriesIntoTheNextTurn() {
    // Speed 60: reaches 120 on the second tick, keeps the surplus of 20.
    var state = [makeCombatant(1, speed: 60)]

    _ = TurnScheduler.advance(&state)
    #expect(state[0].turnMeter == 20)
}

@Test func scheduleIsReproducible() {
    let setup = [
        makeCombatant(1, speed: 7),
        makeCombatant(2, speed: 11),
        makeCombatant(3, speed: 11)
    ]

    #expect(schedule(setup, turns: 50) == schedule(setup, turns: 50))
}

@Test func tiesBreakOnSpeedThenOrder() {
    // Equal speed, equal meter — lower index must win, every time.
    let order = schedule([
        makeCombatant(1, speed: 10),
        makeCombatant(2, speed: 10)
    ], turns: 2)

    #expect(order == [1, 2])
}
