import SpriteKit
import StepOutCore

/// One fighter on screen: a coloured block, a name, and an HP bar.
/// Deliberately geometric — no sprite assets exist and none are needed yet.
final class CombatantNode: SKSpriteNode {

    private let nameLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let hpLabel = SKLabelNode(fontNamed: "Menlo")
    private let hpBarBack = SKSpriteNode()
    private let hpBarFill = SKSpriteNode()

    private let combatantID: CombatantID
    private let baseColor: SKColor
    private var maxHP: Int

    private static let barWidth: CGFloat = 96

    /// Set by the scene while it is waiting for a target choice.
    var onTap: ((CombatantID) -> Void)?

    init(combatant: Combatant) {
        self.combatantID = combatant.id
        self.maxHP = combatant.maxHP

        let tint: SKColor = combatant.side == .player
            ? SKColor(red: 0.42, green: 0.72, blue: 0.95, alpha: 1)
            : SKColor(red: 0.85, green: 0.36, blue: 0.36, alpha: 1)
        self.baseColor = tint

        super.init(texture: nil, color: tint, size: CGSize(width: 64, height: 64))

        nameLabel.text = combatant.name
        nameLabel.fontSize = 13
        nameLabel.position = CGPoint(x: 0, y: 42)
        addChild(nameLabel)

        hpBarBack.color = SKColor(white: 0.2, alpha: 1)
        hpBarBack.size = CGSize(width: Self.barWidth, height: 7)
        hpBarBack.position = CGPoint(x: 0, y: -46)
        addChild(hpBarBack)

        hpBarFill.color = SKColor(red: 0.4, green: 0.85, blue: 0.5, alpha: 1)
        hpBarFill.size = CGSize(width: Self.barWidth, height: 7)
        hpBarFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpBarFill.position = CGPoint(x: -Self.barWidth / 2, y: -46)
        addChild(hpBarFill)

        hpLabel.fontSize = 11
        hpLabel.position = CGPoint(x: 0, y: -64)
        addChild(hpLabel)

        update(with: combatant)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    // MARK: - Display

    func update(with combatant: Combatant?) {
        guard let combatant else { return }
        maxHP = combatant.maxHP

        let ratio = CGFloat(combatant.currentHP) / CGFloat(max(1, combatant.maxHP))
        hpBarFill.run(.resize(toWidth: Self.barWidth * max(0, ratio), duration: 0.2))
        hpLabel.text = "\(combatant.currentHP)/\(combatant.maxHP)"

        hpBarFill.color = ratio < 0.3
            ? SKColor(red: 0.9, green: 0.4, blue: 0.3, alpha: 1)
            : SKColor(red: 0.4, green: 0.85, blue: 0.5, alpha: 1)
    }

    func setActive(_ active: Bool) {
        run(.scale(to: active ? 1.12 : 1.0, duration: 0.12))
    }

    /// Flash red on damage, then restore the original tint. `colorize`
    /// overwrites `color`, so resetting the blend factor alone is not enough.
    /// SpriteKit has no run(_:withKey:completion:), hence the trailing
    /// SKAction.run to deliver the callback.
    func flashDamage(completion: @escaping () -> Void) {
        removeAction(forKey: "flash")
        run(.sequence([
            .colorize(with: .systemRed, colorBlendFactor: 0.7, duration: 0.06),
            .colorize(with: baseColor, colorBlendFactor: 0.0, duration: 0.18),
            .run(completion)
        ]), withKey: "flash")
    }

    // MARK: - Targeting

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTap?(combatantID)
    }

    /// Pulses while this node is a legal target. Interaction stays off
    /// otherwise so stray taps cannot interrupt an enemy turn.
    func setTargetable(_ targetable: Bool) {
        isUserInteractionEnabled = targetable
        removeAction(forKey: "targetPulse")

        guard targetable else {
            alpha = 1
            return
        }

        run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.55, duration: 0.45),
            .fadeAlpha(to: 1.0, duration: 0.45)
        ])), withKey: "targetPulse")
    }

    // MARK: - Floating labels

    func showDamage(_ amount: Int) {
        float(text: "-\(amount)", color: .white)
    }

    func showHeal(_ amount: Int) {
        float(text: "+\(amount)", color: .systemGreen)
    }

    func showLabel(_ text: String) {
        float(text: text, color: .systemYellow)
    }

    private func float(text: String, color: SKColor) {
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = 20
        label.fontColor = color
        label.position = CGPoint(x: 0, y: 20)
        label.zPosition = 10
        addChild(label)

        label.run(.sequence([
            .group([.moveBy(x: 0, y: 48, duration: 0.6),
                    .fadeOut(withDuration: 0.6)]),
            .removeFromParent()
        ]))
    }
}
