import SpriteKit
import StepOutCore

/// Renders one battle. Owns no rules — it asks the core what happened and
/// replays the resulting events as animation.
final class BattleScene: SKScene {

    // MARK: - State

    private var state: BattleState
    private var nodes: [CombatantID: CombatantNode] = [:]
    private var isBusy = false
    private var currentActor: CombatantID?

    private let menu = ActionMenuNode()

    /// Reports the outcome plus Neo's surviving state, so HP carries into
    /// the next battle of the run.
    var onBattleEnded: ((_ victory: Bool, _ neo: Combatant) -> Void)?

    // MARK: - Init

    init(size: CGSize, state: BattleState) {
        self.state = state
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.07, green: 0.05, blue: 0.08, alpha: 1)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        layoutMenu()
        layoutAll()
        advance()
    }

    /// SpriteView resizes the scene after didMove when it ignores the safe
    /// area, so positions must be recomputed rather than set once.
    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard !nodes.isEmpty else { return }
        layoutAll()
    }

    private func layoutMenu() {
        menu.onAttack = { [weak self] in self?.chooseTarget() }
        menu.onGuard = { [weak self] in self?.submit(.guardSelf) }
        menu.isHidden = true
        addChild(menu)
    }

    private func layoutAll() {
        layoutCombatants()
        menu.position = CGPoint(x: size.width / 2, y: 90)
    }

    /// Creates any missing nodes and repositions everything.
    /// Safe to call repeatedly — used on resize and after a summon.
    private func layoutCombatants() {
        let heroes = state.combatants.filter { $0.side == .player && $0.isAlive }
        let foes = state.combatants.filter { $0.side == .enemy && $0.isAlive }

        for (index, hero) in heroes.enumerated() {
            let node = nodes[hero.id] ?? CombatantNode(combatant: hero)
            if node.parent == nil {
                addChild(node)
                nodes[hero.id] = node
            }
            node.position = CGPoint(
                x: size.width * 0.72,
                y: size.height * 0.50 - CGFloat(index) * 150
            )
        }

        for (index, foe) in foes.enumerated() {
            let node = nodes[foe.id] ?? CombatantNode(combatant: foe)
            if node.parent == nil {
                addChild(node)
                nodes[foe.id] = node
            }
            node.position = CGPoint(
                x: size.width * 0.28,
                y: size.height * 0.70 - CGFloat(index) * 150
            )
        }
    }

    // MARK: - Turn loop

    /// Asks the core whose turn it is, then either shows the menu or lets
    /// the AI decide.
    private func advance() {
        guard !isBusy else { return }

        let step = Resolver.nextTurn(state)
        state = step.state

        play(step.events) { [weak self] in
            guard let self else { return }

            guard let actor = step.actor else {
                let neo = self.state.combatants.first { $0.side == .player }
                self.onBattleEnded?(self.state.playerWon, neo ?? self.fallbackNeo())
                return
            }

            self.currentActor = actor
            self.highlight(actor)

            guard let combatant = self.state.combatant(actor) else { return }

            if combatant.side == .player {
                self.menu.isHidden = false
            } else {
                let action = EnemyAI.decide(for: actor, in: self.state)
                self.run(.wait(forDuration: 0.4)) {
                    self.submit(action)
                }
            }
        }
    }

    private func submit(_ action: BattleAction) {
        guard let actor = currentActor else { return }

        exitTargeting()
        menu.isHidden = true
        clearHighlights()

        let result = Resolver.apply(action, by: actor, to: state)
        state = result.state

        play(result.events) { [weak self] in
            self?.advance()
        }
    }

    /// Enters targeting mode: living enemies pulse and become tappable.
    private func chooseTarget() {
        let targets = state.living(on: .enemy)

        // With a single enemy there is no decision to make.
        guard targets.count > 1 else {
            if let only = targets.first { submit(.attack(target: only.id)) }
            return
        }

        menu.isHidden = true

        for target in targets {
            nodes[target.id]?.onTap = { [weak self] id in
                self?.submit(.attack(target: id))
            }
            nodes[target.id]?.setTargetable(true)
        }
    }

    private func exitTargeting() {
        for node in nodes.values {
            node.setTargetable(false)
            node.onTap = nil
        }
    }

    // MARK: - Event playback

    /// Turns a list of BattleEvents into a queue of animations.
    /// This is the entire contract with the core: no rules live here.
    private func play(_ events: [BattleEvent], completion: @escaping () -> Void) {
        guard !events.isEmpty else { return completion() }

        isBusy = true
        var queue = events

        func step() {
            guard !queue.isEmpty else {
                self.isBusy = false
                return completion()
            }
            let event = queue.removeFirst()
            animate(event) { step() }
        }
        step()
    }

    private func animate(_ event: BattleEvent, done: @escaping () -> Void) {
        switch event {

        case .attacked(let source, let target):
            guard let attacker = nodes[source], let victim = nodes[target] else {
                return done()
            }
            let direction: CGFloat = attacker.position.x > victim.position.x ? -1 : 1
            attacker.run(.sequence([
                .moveBy(x: 26 * direction, y: 0, duration: 0.09),
                .moveBy(x: -26 * direction, y: 0, duration: 0.12)
            ]), completion: done)

        case .damaged(let id, let amount):
            guard let node = nodes[id] else { return done() }
            node.showDamage(amount)
            node.update(with: state.combatant(id))
            node.flashDamage(completion: done)

        case .healed(let id, let amount):
            nodes[id]?.showHeal(amount)
            nodes[id]?.update(with: state.combatant(id))
            run(.wait(forDuration: 0.25), completion: done)

        case .died(let id):
            guard let node = nodes[id] else { return done() }
            // Remove from the dictionary first so later events cannot target
            // a corpse, and call removeFromParent inside the completion —
            // detaching a node cancels its actions, so a .removeFromParent()
            // inside the sequence would swallow the callback.
            nodes.removeValue(forKey: id)
            node.setTargetable(false)
            node.onTap = nil
            node.run(.group([
                .fadeOut(withDuration: 0.35),
                .scale(to: 0.7, duration: 0.35)
            ])) {
                node.removeFromParent()
                done()
            }

        case .guarding(let id):
            nodes[id]?.showLabel("GUARD")
            run(.wait(forDuration: 0.25), completion: done)

        case .summoned(let id, _):
            spawnNode(for: id)
            run(.wait(forDuration: 0.3), completion: done)

        case .buffed(let id, _):
            nodes[id]?.showLabel("DEF+")
            run(.wait(forDuration: 0.2), completion: done)

        case .hastened(let id):
            nodes[id]?.showLabel("SPD+")
            run(.wait(forDuration: 0.2), completion: done)

        case .turnStarted, .guardExpired, .battleEnded:
            done()
        }
    }

    private func spawnNode(for id: CombatantID) {
        guard state.combatant(id) != nil, nodes[id] == nil else { return }
        layoutCombatants()
        nodes[id]?.alpha = 0
        nodes[id]?.run(.fadeIn(withDuration: 0.3))
    }

    // MARK: - Highlight

    private func highlight(_ id: CombatantID) {
        clearHighlights()
        nodes[id]?.setActive(true)
    }

    private func clearHighlights() {
        nodes.values.forEach { $0.setActive(false) }
    }

    /// Only reachable if the player combatant vanished, which should not
    /// happen — dead combatants stay in state, they are only hidden.
    private func fallbackNeo() -> Combatant {
        Combatant(id: CombatantID(0), name: "Neo", side: .player,
                  maxHP: 1, attack: 1, defense: 0, speed: 1)
    }
}
