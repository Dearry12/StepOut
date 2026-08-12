import Testing
import Foundation
@testable import StepOutCore

private struct Summary {
    let winRate: Double
    let medianDepth: Int
    let averageLevel: Double
}

private func simulate(
    path: UpgradePath?,
    pool: [Upgrade],
    runs: Int = 2_000
) -> Summary {
    var results: [RunSimulator.Result] = []
    for seed in 0..<UInt64(runs) {
        results.append(RunSimulator.run(seed: seed, preferredPath: path, pool: pool))
    }

    let wins = results.filter(\.escaped).count
    let depths = results.map(\.depthReached).sorted()

    return Summary(
        winRate: Double(wins) / Double(runs),
        medianDepth: depths[runs / 2],
        averageLevel: Double(results.reduce(0) { $0 + $1.level }) / Double(runs)
    )
}


@Test func runSimulationIsDeterministic() {
    let a = RunSimulator.run(seed: 12345)
    let b = RunSimulator.run(seed: 12345)

    #expect(a.depthReached == b.depthReached)
    #expect(a.ownedIDs == b.ownedIDs)
}

@Test func runsTerminate() {
    // Guards against an infinite loop in the battle or run layer.
    for seed in 0..<200 {
        let result = RunSimulator.run(seed: UInt64(seed))
        #expect(result.depthReached >= 0)
        #expect(result.depthReached <= RunState.startingDepth)
    }
}

@Test func reportBalanceNumbers() {
    let paths: [(String, UpgradePath?)] = [
        ("greedy", nil),
        ("brink", .brink),
        ("tempo", .tempo),
        ("riposte", .riposte),
        ("neutral", .neutral)
    ]

    // A new player has only the six default unlocks. A veteran has bought
    // every Memory. Both are worth measuring — they are different games.
    let fresh = MetaState().pool
    let veteran = UpgradeCatalog.all

    for (label, pool) in [("NEW PLAYER", fresh), ("ALL UNLOCKED", veteran)] {
        print("\n=== StepOut balance — \(label) (\(pool.count) upgrades) ===")
        for (name, path) in paths {
            let s = simulate(path: path, pool: pool)
            print(String(
                format: "%-8@  win %.1f%%   median depth %2d   avg level %.1f",
                name as NSString, s.winRate * 100, s.medianDepth, s.averageLevel
            ))
        }
    }
    print("")

    #expect(Bool(true))
}
