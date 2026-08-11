import Testing
@testable import StepOutCore

@Test func sameSeedProducesSameSequence() {
    var a = SeededRNG(seed: 42)
    var b = SeededRNG(seed: 42)

    let seqA = (0..<100).map { _ in a.next() }
    let seqB = (0..<100).map { _ in b.next() }

    #expect(seqA == seqB)
}

@Test func differentSeedsProduceDifferentSequences() {
    var a = SeededRNG(seed: 1)
    var b = SeededRNG(seed: 2)

    #expect(a.next() != b.next())
}

@Test func intStaysWithinRange() {
    var rng = SeededRNG(seed: 7)

    for _ in 0..<1_000 {
        let value = rng.int(in: 3...9)
        #expect((3...9).contains(value))
    }
}

@Test func weightedPickRespectsWeights() {
    var rng = SeededRNG(seed: 99)
    var counts = ["common": 0, "rare": 0, "legendary": 0]

    for _ in 0..<10_000 {
        let picked = rng.weightedPick([
            (value: "common", weight: 60),
            (value: "rare", weight: 32),
            (value: "legendary", weight: 8)
        ])!
        counts[picked, default: 0] += 1
    }

    #expect(abs(Double(counts["common"]!) / 10_000 - 0.60) < 0.03)
    #expect(abs(Double(counts["rare"]!) / 10_000 - 0.32) < 0.03)
    #expect(abs(Double(counts["legendary"]!) / 10_000 - 0.08) < 0.02)
}

@Test func weightedPickReturnsNilForEmptyInput() {
    var rng = SeededRNG(seed: 5)
    let result: String? = rng.weightedPick([])
    #expect(result == nil)
}
