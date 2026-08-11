/// Tick-accumulator turn order.
///
/// Every tick each living combatant adds its `speed` to `turnMeter`.
/// The first to reach `threshold` acts, then pays that threshold back.
///
/// The consequence that matters: a combatant with double the speed
/// genuinely acts twice as often — not merely first.
public enum TurnScheduler {

    public static let threshold = 100

    /// Advances the clock until someone is ready, mutating their meters.
    /// Returns the combatant whose turn it is, or nil if the battle
    /// cannot proceed (nobody alive, or nobody able to move).
    public static func advance(_ combatants: inout [Combatant]) -> CombatantID? {

        let living = combatants.indices.filter { combatants[$0].isAlive }
        guard !living.isEmpty else { return nil }
        guard living.contains(where: { combatants[$0].speed > 0 }) else { return nil }

        while true {
            if let index = readyIndex(in: combatants, among: living) {
                combatants[index].turnMeter -= threshold
                return combatants[index].id
            }
            for index in living {
                combatants[index].turnMeter += combatants[index].speed
            }
        }
    }

    /// Highest meter at or above the threshold wins.
    /// Ties break on speed, then on array order — never on chance,
    /// so the whole schedule stays reproducible.
    private static func readyIndex(
        in combatants: [Combatant],
        among living: [Int]
    ) -> Int? {
        living
            .filter { combatants[$0].turnMeter >= threshold }
            .max { lhs, rhs in
                let l = combatants[lhs], r = combatants[rhs]
                if l.turnMeter != r.turnMeter { return l.turnMeter < r.turnMeter }
                if l.speed != r.speed { return l.speed < r.speed }
                return lhs > rhs
            }
    }
}
