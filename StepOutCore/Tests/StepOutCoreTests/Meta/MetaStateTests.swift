import Testing
import Foundation
@testable import StepOutCore

@Test func poolStartsWithOnlyDefaultUnlocks() {
    let meta = MetaState()
    let allDefault = meta.pool.allSatisfy(\.unlockedByDefault)

    #expect(allDefault)
    #expect(!meta.lockedUpgrades.isEmpty)
}

@Test func unlockingAddsToThePoolAndSpendsShards() {
    var meta = MetaState(shards: 500)
    guard let locked = meta.lockedUpgrades.first else { return }
    let price = meta.cost(of: locked)

    let succeeded = meta.unlock(locked)

    #expect(succeeded)
    #expect(meta.shards == 500 - price)
    #expect(meta.pool.contains(locked))
}

@Test func unlockingFailsWithoutEnoughShards() {
    var meta = MetaState(shards: 0)
    guard let locked = meta.lockedUpgrades.first else { return }

    let succeeded = meta.unlock(locked)

    #expect(!succeeded)
    #expect(!meta.pool.contains(locked))
}

@Test func unlockingTwiceIsRefused() {
    var meta = MetaState(shards: 1_000)
    guard let locked = meta.lockedUpgrades.first else { return }

    let succeeded = meta.unlock(locked)

    #expect(succeeded)
    #expect(!meta.canAfford(locked))
}

@Test func provisionsRunOut() {
    var meta = MetaState(shards: 10_000)
    for _ in 0..<MetaState.provisions.count { meta.buyProvision() }

    let extra = meta.buyProvision()

    #expect(meta.nextProvision == nil)
    #expect(!extra)
}

@Test func recordingARunUpdatesTheTally() {
    var meta = MetaState()
    meta.record(payout: 90, depthReached: 4, escaped: false)

    #expect(meta.shards == 90)
    #expect(meta.runsAttempted == 1)
    #expect(meta.runsEscaped == 0)
    #expect(meta.deepestReached == 4)
}

@Test func deepestReachedKeepsTheBestResult() {
    var meta = MetaState()
    meta.record(payout: 0, depthReached: 3, escaped: false)
    meta.record(payout: 0, depthReached: 8, escaped: false)

    // Lower depth is deeper progress — 3 beats 8.
    #expect(meta.deepestReached == 3)
}

@Test func metaSurvivesEncoding() throws {
    var meta = MetaState(shards: 300)
    meta.buyProvision()
    if let locked = meta.lockedUpgrades.first { meta.unlock(locked) }

    let data = try JSONEncoder().encode(meta)
    let restored = try JSONDecoder().decode(MetaState.self, from: data)

    #expect(restored == meta)
}
