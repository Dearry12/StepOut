import SwiftUI
import SpriteKit
import StepOutCore

struct ContentView: View {

    @State private var scene: BattleScene?
    @State private var result: String?

    /// Bumped on every restart. Used as the SpriteView's identity so SwiftUI
    /// tears down the finished scene instead of reusing it — without this,
    /// SpriteView presents its scene once and ignores later assignments.
    @State private var runID = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 0.07, green: 0.05, blue: 0.08)
                    .ignoresSafeArea()

                if let scene {
                    SpriteView(scene: scene)
                        .id(runID)
                        .ignoresSafeArea()
                }

                if let result {
                    VStack(spacing: 16) {
                        Text(result)
                            .font(.system(.title, design: .monospaced))
                            .foregroundStyle(.white)
                        Button("RESTART") { start(size: geometry.size) }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(32)
                    .background(.black.opacity(0.85), in: .rect(cornerRadius: 16))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .onAppear { start(size: geometry.size) }
        }
    }

    private func start(size: CGSize) {
        result = nil
        runID += 1

        var rng = SeededRNG(seed: UInt64.random(in: 0...9_999))
        let enemies = EnemyCatalog.encounter(depth: 10, rng: &rng)

        let neo = Combatant(
            id: CombatantID(0), name: "Neo", side: .player,
            maxHP: 60, attack: 8, defense: 2, speed: 10
        )

        let battle = BattleState(
            combatants: [neo] + enemies,
            playerModifiers: [],
            rng: rng
        )

        let newScene = BattleScene(size: size, state: battle)
        newScene.onBattleEnded = { victory in
            result = victory ? "VICTORY" : "DEFEAT"
        }
        scene = newScene
    }
}
