/// Everything known about one damage calculation while it is being built up.
/// Modifiers mutate this; nothing else touches it.
public struct DamageContext {

    public let source: Combatant
    public let target: Combatant

    /// Multiplier belonging to the action itself (Attack = 1.0).
    public let skillMultiplier: Double

    /// Added before multipliers — so multipliers amplify it.
    public var flatBonus: Int = 0

    /// Added after multipliers — so it lands unamplified.
    public var postFlatBonus: Int = 0

    /// All proportional effects, accumulated by multiplication.
    public var multiplier: Double = 1.0

    /// How many separate hits this action produces.
    public var hitCount: Int = 1

    /// Scale applied to each individual hit (Flurry: 2 hits at 0.6 each).
    public var perHitScale: Double = 1.0

    public var ignoresDefense: Bool = false

    public init(source: Combatant, target: Combatant, skillMultiplier: Double = 1.0) {
        self.source = source
        self.target = target
        self.skillMultiplier = skillMultiplier
    }
}

/// One rule that alters damage. Every upgrade that touches damage
/// contributes exactly one of these — never an `if` inside the resolver.
public protocol DamageModifier {
    /// Lower runs earlier. See DamagePriority.
    var priority: Int { get }
    var name: String { get }
    func apply(to context: inout DamageContext)
}

/// Named tiers so priorities stay readable instead of magic numbers.
public enum DamagePriority {
    /// Flat additions that multipliers should amplify.
    public static let flat = 100
    /// Conditional multipliers (Desperate, Fury).
    public static let conditional = 200
    /// Splitting one attack into several (Flurry).
    public static let split = 300
    /// Global penalties (Ironhide, Light Blade).
    public static let penalty = 400
    /// Flat additions that must NOT be amplified (Cadence).
    public static let postFlat = 450
    /// Defense-piercing and other target-side rules.
    public static let piercing = 500
}

public enum DamagePipeline {

    /// Runs every modifier in priority order, then computes the hits.
    /// Returns one value per hit — never a single lump sum, because the
    /// presentation layer needs to animate each hit separately.
    public static func resolve(
        _ context: DamageContext,
        modifiers: [DamageModifier]
    ) -> [Int] {

        var ctx = context

        // Stable sort: equal priorities keep their declared order, so the
        // result never depends on how the upgrade array happened to be built.
        let ordered = modifiers
            .enumerated()
            .sorted { lhs, rhs in
                lhs.element.priority != rhs.element.priority
                    ? lhs.element.priority < rhs.element.priority
                    : lhs.offset < rhs.offset
            }
            .map(\.element)

        for modifier in ordered {
            modifier.apply(to: &ctx)
        }

        guard ctx.hitCount > 0 else { return [] }

        var base = Double(ctx.source.attack) * ctx.skillMultiplier
        base += Double(ctx.flatBonus)
        base *= ctx.multiplier
        base += Double(ctx.postFlatBonus)
        base *= ctx.perHitScale

        let defense = ctx.ignoresDefense ? 0 : ctx.target.defense

        return (0..<ctx.hitCount).map { _ in
                    let raw = base - Double(defense)
                    // Armour caps out: a hit always lands for at least 10% of its
                    // pre-mitigation value, so stacking DEF can never trivialise
                    // an enemy entirely.
                    return max(Int((base * 0.1).rounded()), max(1, Int(raw.rounded())))
                }
    }
}

// MARK: - Built-in modifiers

/// Whetstone: +3 ATK. Amplified by multipliers.
public struct FlatDamageModifier: DamageModifier {
    public let priority = DamagePriority.flat
    public let name: String
    public let amount: Int

    public init(name: String, amount: Int) {
        self.name = name
        self.amount = amount
    }

    public func apply(to context: inout DamageContext) {
        context.flatBonus += amount
    }
}

/// Desperate: +50% damage below 30% HP.
public struct LowHealthModifier: DamageModifier {
    public let priority = DamagePriority.conditional
    public let name = "Desperate"
    public let threshold: Double
    public let bonus: Double

    public init(threshold: Double = 0.3, bonus: Double = 0.5) {
        self.threshold = threshold
        self.bonus = bonus
    }

    public func apply(to context: inout DamageContext) {
        let ratio = Double(context.source.currentHP) / Double(context.source.maxHP)
        guard ratio < threshold else { return }
        context.multiplier *= (1.0 + bonus)
    }
}

/// Fury: +1 ATK per 10 HP missing. Scales itself off live state.
public struct MissingHealthModifier: DamageModifier {
    public let priority = DamagePriority.flat
    public let name = "Fury"

    public init() {}

    public func apply(to context: inout DamageContext) {
        let missing = context.source.maxHP - context.source.currentHP
        context.flatBonus += missing / 10
    }
}

/// Flurry: two hits at 60% each.
public struct MultiHitModifier: DamageModifier {
    public let priority = DamagePriority.split
    public let name = "Flurry"
    public let hits: Int
    public let scale: Double

    public init(hits: Int = 2, scale: Double = 0.6) {
        self.hits = hits
        self.scale = scale
    }

    public func apply(to context: inout DamageContext) {
        context.hitCount = hits
        context.perHitScale *= scale
    }
}

/// Ironhide (-40%), Light Blade (-30%).
public struct PenaltyModifier: DamageModifier {
    public let priority = DamagePriority.penalty
    public let name: String
    public let reduction: Double

    public init(name: String, reduction: Double) {
        self.name = name
        self.reduction = reduction
    }

    public func apply(to context: inout DamageContext) {
        context.multiplier *= (1.0 - reduction)
    }
}

/// Cadence: +5 flat, deliberately unamplified.
public struct PostFlatModifier: DamageModifier {
    public let priority = DamagePriority.postFlat
    public let name: String
    public let amount: Int

    public init(name: String, amount: Int) {
        self.name = name
        self.amount = amount
    }

    public func apply(to context: inout DamageContext) {
        context.postFlatBonus += amount
    }
}
