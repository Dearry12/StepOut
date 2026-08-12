import SwiftUI
import SpriteKit
import StepOutCore

struct ContentView: View {

    @State private var controller = RunController(seed: UInt64.random(in: 0...999_999))
    @State private var scene: BattleScene?
    @State private var battleID = 0
    @State private var lastDoorWasElite = false
    @State private var showingBuild = false

    /// Depth and shards captured at the moment the run ended, since the
    /// controller keeps mutating underneath.
    @State private var finalDepth = 0
    @State private var finalShards = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 0.07, green: 0.05, blue: 0.08)
                    .ignoresSafeArea()

                content(size: geometry.size)

                if showsBuildButton {
                    buildButton
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .animation(.easeInOut(duration: 0.25), value: controller.phase)
            .sheet(isPresented: $showingBuild) {
                BuildSheet(
                    neo: controller.run.neo,
                    level: controller.run.level,
                    depth: controller.run.depth,
                    owned: controller.run.owned
                )
                .presentationDetents([.medium, .large])
            }
        }
    }

    @ViewBuilder
    private func content(size: CGSize) -> some View {
        switch controller.phase {

        case .choosingDoor:
            DoorChoiceView(
                depth: controller.run.depth,
                zone: controller.run.zone,
                doors: controller.run.doors
            ) { door in
                enter(door, size: size)
            }
            .transition(.opacity)

        case .inBattle:
            if let scene {
                SpriteView(scene: scene)
                    .id(battleID)
                    .ignoresSafeArea()
                    .overlay(alignment: .top) { battleHUD }
            }

        case .choosingUpgrade:
            UpgradeChoiceView(
                level: controller.run.level,
                offer: controller.pendingOffer
            ) { upgrade in
                controller.take(upgrade)
                captureIfEscaped()
            }
            .transition(.opacity)

        case .atAltar:
            AltarView(depth: controller.run.depth) { choice in
                controller.resolveAltar(choice)
                captureIfEscaped()
            }
            .transition(.opacity)

        case .atMerchant:
            MerchantView(
                currentHP: controller.run.neo.currentHP,
                maxHP: controller.run.neo.maxHP,
                canAfford: { controller.canAfford($0) }
            ) { offer in
                controller.buy(offer)
                captureIfEscaped()
            }
            .transition(.opacity)

        case .atRift:
            RiftView(
                depth: controller.run.depth,
                shards: controller.run.shards,
                onTake: {
                    capture(ending: .rift)
                    controller.takeRift()
                },
                onDecline: { controller.declineRift() }
            )
            .transition(.opacity)

        case .ended(let escaped):
            RunEndView(
                escaped: escaped,
                depthReached: finalDepth,
                shards: finalShards,
                onRestart: restart
            )
            .transition(.opacity)
        }
    }

    // MARK: - Chrome

    /// Depth and level while fighting, so the run stays legible mid-battle.
    private var battleHUD: some View {
        HStack {
            Text("DEPTH \(controller.run.depth)")
            Spacer()
            Text("LV \(controller.run.level)")
        }
        .font(.system(size: 12, weight: .semibold, design: .monospaced))
        .foregroundStyle(.white.opacity(0.55))
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    /// Hidden only on the end screen, where there is no build left to inspect.
    private var showsBuildButton: Bool {
        if case .ended = controller.phase { return false }
        return true
    }

    private var buildButton: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Button { showingBuild = true } label: {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 42, height: 42)
                        .background(.white.opacity(0.08), in: .circle)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 20)
                .padding(.bottom, 28)
            }
        }
    }

    // MARK: - Flow

    private func enter(_ door: Door, size: CGSize) {
        lastDoorWasElite = door.kind == .elite
        let enemies = controller.enter(door)

        // Altars and merchants set their own phase and produce no combatants.
        guard !enemies.isEmpty else { return }

        battleID += 1

        var neo = controller.run.neo
        neo.turnMeter = 0

        let battle = BattleState(
            combatants: [neo] + enemies,
            playerModifiers: controller.run.modifiers,
            rng: controller.run.rng
        )

        let newScene = BattleScene(size: size, state: battle)
        newScene.onBattleEnded = { victory, survivingNeo in
            if !victory { capture(ending: .died) }
            controller.resolveBattle(
                victory: victory,
                neo: survivingNeo,
                wasElite: lastDoorWasElite
            )
            captureIfEscaped()
        }
        scene = newScene
    }

    /// The end screen needs numbers from before the controller moved on.
    private func capture(ending: RunState.Ending) {
        finalDepth = controller.run.depth
        finalShards = controller.payout(ending: ending)
    }

    /// Escaping can trigger from a battle, an upgrade pick, an altar, or a
    /// merchant on the final depth, so every path funnels through here.
    private func captureIfEscaped() {
        if case .ended(let escaped) = controller.phase, escaped {
            capture(ending: .escaped)
        }
    }

    private func restart() {
        controller = RunController(seed: UInt64.random(in: 0...999_999))
        scene = nil
        battleID = 0
    }
}
