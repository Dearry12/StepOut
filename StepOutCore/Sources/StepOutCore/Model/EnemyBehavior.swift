/// What an enemy does on its turn, beyond attacking.
/// Kept as an enum rather than a closure so encounters stay printable
/// and comparable in tests.
public enum EnemyBehavior: String, Sendable {

    /// Attacks the weakest living hero. The tuning baseline.
    case plain

    /// Attacks whoever acted most recently.
    case opportunist

    /// Summons an ally every few turns, up to a cap.
    case summoner

    /// Grants defense to every other living enemy. Never attacks.
    case warden

    /// Gains speed permanently on dropping below half health.
    case frantic

    /// Copies the damage of the last hit it received.
    case reader
}
