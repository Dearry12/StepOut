import Foundation

public struct EnemyTemplate: Sendable {
    public let name: String
    public let hpScale: Double
    public let attackScale: Double
    public let speed: Int
    public let defense: Int
    public let minDepth: Int
    public let maxDepth: Int
    public let behavior: EnemyBehavior
}
public enum EnemyCatalog {

    public static let baseHP = 20.0
    public static let baseAttack = 6.0
    public static let hpGrowth = 1.14
    public static let attackGrowth = 1.14

    public static let all: [EnemyTemplate] = [
            EnemyTemplate(name: "Sludge", hpScale: 1.0, attackScale: 1.0,
                          speed: 8, defense: 0, minDepth: 1, maxDepth: 12,
                          behavior: .plain),
            EnemyTemplate(name: "Gnaw", hpScale: 0.7, attackScale: 0.9,
                          speed: 14, defense: 0, minDepth: 1, maxDepth: 12,
                          behavior: .opportunist),
            EnemyTemplate(name: "Brood", hpScale: 1.2, attackScale: 0.8,
                          speed: 6, defense: 1, minDepth: 5, maxDepth: 12,
                          behavior: .summoner),
            EnemyTemplate(name: "Reader", hpScale: 1.0, attackScale: 1.1,
                          speed: 10, defense: 1, minDepth: 1, maxDepth: 8,
                          behavior: .reader),
            EnemyTemplate(name: "Warden", hpScale: 1.6, attackScale: 0.5,
                          speed: 5, defense: 4, minDepth: 1, maxDepth: 8,
                          behavior: .warden),
            EnemyTemplate(name: "Frayed", hpScale: 1.3, attackScale: 1.2,
                          speed: 11, defense: 2, minDepth: 1, maxDepth: 4,
                          behavior: .frantic)
        ]
    /// Builds one enemy scaled to a depth. See PRD §8.1.
    public static func make(
        _ template: EnemyTemplate,
        depth: Int,
        id: Int,
        eliteMultiplier: Double = 1.0
    ) -> Combatant {
        let steps = Double(startingDepth - depth)
        let hp = baseHP * template.hpScale * pow(hpGrowth, steps) * eliteMultiplier
        let atk = baseAttack * template.attackScale * pow(attackGrowth, steps)
            * (eliteMultiplier > 1 ? 1.4 : 1.0)

        return Combatant(
                    id: CombatantID(id),
                    name: template.name,
                    side: .enemy,
                    maxHP: max(1, Int(hp.rounded())),
                    attack: max(1, Int(atk.rounded())),
                    defense: template.defense,
                    speed: template.speed,
                    behavior: template.behavior
                )    }

    /// One encounter: 1–3 enemies appropriate to the depth.
    public static func encounter(
        depth: Int,
        rng: inout SeededRNG,
        isElite: Bool = false
    ) -> [Combatant] {

        let available = all.filter { depth >= $0.minDepth && depth <= $0.maxDepth }
        guard !available.isEmpty else { return [] }

        let count = isElite ? 1 : (depth >= 9 ? rng.int(in: 1...2) : rng.int(in: 1...3))

        return (0..<count).compactMap { offset in
            guard let template = rng.pick(available) else { return nil }
            return make(template, depth: depth, id: 100 + offset,
                        eliteMultiplier: isElite ? 2.5 : 1.0)
        }
    }

    private static let startingDepth = RunState.startingDepth
}
