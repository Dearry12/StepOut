/// Static catalogue. Balancing happens here and nowhere else —
/// no logic file should ever hold a tuning number.
public enum UpgradeCatalog {

    public static let all: [Upgrade] = [

        // MARK: Neutral

        Upgrade(
            id: "vigor", name: "Vigor",
            detail: "+15 max HP.",
            path: .neutral, rarity: .common,
            effect: .statBonus(maxHP: 15),
            unlockedByDefault: true
        ),
        Upgrade(
            id: "whetstone", name: "Whetstone",
            detail: "+3 ATK.",
            path: .neutral, rarity: .common,
            effect: .damageModifier { FlatDamageModifier(name: "Whetstone", amount: 3) },
            unlockedByDefault: true
        ),
        Upgrade(
            id: "plating", name: "Plating",
            detail: "+2 DEF.",
            path: .neutral, rarity: .common,
            effect: .statBonus(defense: 1),
            unlockedByDefault: true
        ),

        // MARK: Brink

        Upgrade(
            id: "desperate", name: "Desperate",
            detail: "+50% damage while below 30% HP.",
            path: .brink, rarity: .common,
            effect: .damageModifier { LowHealthModifier() },
            unlockedByDefault: true
        ),
        Upgrade(
            id: "scar", name: "Scar",
            detail: "−10 max HP, +4 ATK.",
            path: .brink, rarity: .common,
            effect: .statBonus(maxHP: -10, attack: 4),
            unlockedByDefault: true
        ),
        Upgrade(
            id: "fury", name: "Fury",
            detail: "+1 ATK for every 10 HP missing.",
            path: .brink, rarity: .rare,
            effect: .damageModifier { MissingHealthModifier() },
            unlockedByDefault: false
        ),

        // MARK: Tempo

        Upgrade(
            id: "quickstep", name: "Quickstep",
            detail: "+4 SPD.",
            path: .tempo, rarity: .common,
            effect: .statBonus(speed: 4),
            unlockedByDefault: true
        ),
        Upgrade(
            id: "light_blade", name: "Light Blade",
            detail: "−30% damage, +6 SPD.",
            path: .tempo, rarity: .common,
            effect: .damageModifier { PenaltyModifier(name: "Light Blade", reduction: 0.3) },
            unlockedByDefault: false
        ),
        Upgrade(
            id: "flurry", name: "Flurry",
            detail: "Attacks strike twice at 60% damage.",
            path: .tempo, rarity: .rare,
            effect: .damageModifier { MultiHitModifier() },
            unlockedByDefault: false
        ),

        // MARK: Riposte

        Upgrade(
                    id: "temper", name: "Temper",
                    detail: "+8 max HP and +2 ATK.",
                    path: .neutral, rarity: .rare,
                    effect: .statBonus(maxHP: 8, attack: 2)
                ),
                Upgrade(
                    id: "sinew", name: "Sinew",
                    detail: "+5 ATK.",
                    path: .brink, rarity: .rare,
                    effect: .damageModifier { FlatDamageModifier(name: "Sinew", amount: 5) }
                ),
                Upgrade(
                    id: "reflex", name: "Reflex",
                    detail: "+6 SPD.",
                    path: .tempo, rarity: .rare,
                    effect: .statBonus(speed: 6)
                ),
        
        Upgrade(
                    id: "stonewall", name: "Stonewall",
                    detail: "+4 DEF.",
                    path: .riposte, rarity: .common,
                    effect: .statBonus(defense: 2),
                    unlockedByDefault: false
                ),

        // MARK: Venom

        Upgrade(
            id: "cadence", name: "Cadence",
            detail: "+5 flat damage, unaffected by multipliers.",
            path: .tempo, rarity: .rare,
            effect: .damageModifier { PostFlatModifier(name: "Cadence", amount: 5) },
            unlockedByDefault: false
        ),
        Upgrade(
            id: "bulwark", name: "Bulwark",
            detail: "+3 DEF.",
            path: .riposte, rarity: .common,
            effect: .statBonus(defense: 2),
            unlockedByDefault: false
        )
    ]

    public static let starting: [Upgrade] = all.filter(\.unlockedByDefault)

    public static func upgrade(id: String) -> Upgrade? {
        all.first { $0.id == id }
    }
}
