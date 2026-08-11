public enum UpgradeRarity: String, CaseIterable, Sendable {
    case common
    case rare
    case legendary

    /// Draw weight. See PRD §5.2.
    public var weight: Int {
        switch self {
        case .common: 60
        case .rare: 32
        case .legendary: 8
        }
    }

    /// Player level at which this rarity starts appearing.
    public var minimumLevel: Int {
        switch self {
        case .common: 1
        case .rare: 3
        case .legendary: 5
        }
    }
}

public enum UpgradePath: String, CaseIterable, Sendable {
    case venom
    case riposte
    case brink
    case tempo
    case neutral
}

/// What an upgrade actually does. Damage-affecting upgrades contribute a
/// modifier; others change stats directly. Keeping this an enum rather than
/// a closure keeps Upgrade comparable and printable, which the tests need.
public enum UpgradeEffect: Sendable {
    case damageModifier(@Sendable () -> DamageModifier)
    case statBonus(maxHP: Int = 0, attack: Int = 0, defense: Int = 0, speed: Int = 0)
}

public struct Upgrade: Identifiable, Sendable {

    public let id: String
    public let name: String
    public let detail: String
    public let path: UpgradePath
    public let rarity: UpgradeRarity
    public let effect: UpgradeEffect

    /// False for upgrades that must be bought as a Memory first.
    public let unlockedByDefault: Bool

    public init(
        id: String,
        name: String,
        detail: String,
        path: UpgradePath,
        rarity: UpgradeRarity,
        effect: UpgradeEffect,
        unlockedByDefault: Bool = false
    ) {
        self.id = id
        self.name = name
        self.detail = detail
        self.path = path
        self.rarity = rarity
        self.effect = effect
        self.unlockedByDefault = unlockedByDefault
    }
}

extension Upgrade: Equatable {
    public static func == (lhs: Upgrade, rhs: Upgrade) -> Bool { lhs.id == rhs.id }
}

extension Upgrade: Hashable {
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
