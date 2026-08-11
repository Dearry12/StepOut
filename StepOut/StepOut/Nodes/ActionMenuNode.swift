import SpriteKit

/// Attack / Guard buttons. Hidden while it is not the player's turn.
final class ActionMenuNode: SKNode {

    var onAttack: (() -> Void)?
    var onGuard: (() -> Void)?

    private let attackButton = ButtonNode(title: "ATTACK")
    private let guardButton = ButtonNode(title: "GUARD")

    override init() {
        super.init()
        isUserInteractionEnabled = false

        attackButton.position = CGPoint(x: -80, y: 0)
        attackButton.onTap = { [weak self] in self?.onAttack?() }
        addChild(attackButton)

        guardButton.position = CGPoint(x: 80, y: 0)
        guardButton.onTap = { [weak self] in self?.onGuard?() }
        addChild(guardButton)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }
}

final class ButtonNode: SKNode {

    var onTap: (() -> Void)?

    private let background = SKShapeNode(
        rectOf: CGSize(width: 140, height: 48), cornerRadius: 10
    )

    init(title: String) {
        super.init()
        isUserInteractionEnabled = true

        background.fillColor = SKColor(white: 0.16, alpha: 1)
        background.strokeColor = SKColor(white: 0.42, alpha: 1)
        addChild(background)

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = title
        label.fontSize = 15
        label.verticalAlignmentMode = .center
        addChild(label)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        background.fillColor = SKColor(white: 0.3, alpha: 1)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        background.fillColor = SKColor(white: 0.16, alpha: 1)
        onTap?()
    }
}
