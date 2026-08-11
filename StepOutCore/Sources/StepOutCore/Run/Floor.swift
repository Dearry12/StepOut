/// What waits behind a door.
public enum RoomKind: String, CaseIterable, Sendable {
    case battle
    case elite
    case altar
    case merchant

    public var icon: String {
        switch self {
        case .battle: "⚔️"
        case .elite: "💀"
        case .altar: "🔥"
        case .merchant: "🏪"
        }
    }

    public var label: String {
        switch self {
        case .battle: "Battle"
        case .elite: "Elite"
        case .altar: "Altar"
        case .merchant: "Merchant"
        }
    }
}

/// One door offer. Contents are visible before choosing — that is what turns
/// a corridor into a decision.
public struct Door: Identifiable, Sendable {
    public let id: Int
    public let kind: RoomKind

    public init(id: Int, kind: RoomKind) {
        self.id = id
        self.kind = kind
    }
}

/// The three narrative bands. Zones change palette and enemy composition
/// every four depths — the cheapest way to make twelve floors feel like a
/// journey.
public enum Zone: String, Sendable {
    case warren
    case archive
    case threshold

    public static func forDepth(_ depth: Int) -> Zone {
        switch depth {
        case 9...12: .warren
        case 5...8: .archive
        default: .threshold
        }
    }

    public var title: String {
        switch self {
        case .warren: "The Warren"
        case .archive: "The Archive"
        case .threshold: "The Threshold"
        }
    }

    public var line: String {
        switch self {
        case .warren:
            "Warm. Wet. Something here is still swallowing."
        case .archive:
            "Dry and orderly. It keeps what it learned from the others."
        case .threshold:
            "There is light here. It is the wrong colour."
        }
    }
}

public enum FloorGenerator {

    /// Weighted room table. Elites and merchants stay out of the first two
    /// floors so a run cannot be ended by its opening choice.
    public static func doors(
        depth: Int,
        rng: inout SeededRNG,
        count: Int = 2
    ) -> [Door] {

        var pool: [(value: RoomKind, weight: Int)] = [
            (.battle, 55),
            (.altar, 18)
        ]

        if depth <= RunState.startingDepth - 2 {
            pool.append((.elite, 15))
            pool.append((.merchant, 12))
        }

        var kinds: [RoomKind] = []
        var available = pool

        for _ in 0..<count {
            guard let picked = rng.weightedPick(available) else { break }
            kinds.append(picked)
            // Two identical doors is not a choice.
            available.removeAll { $0.value == picked }
            if available.isEmpty { available = pool }
        }

        return kinds.enumerated().map { Door(id: $0.offset, kind: $0.element) }
    }
}
