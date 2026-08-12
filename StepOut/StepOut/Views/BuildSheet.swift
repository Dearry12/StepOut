import SwiftUI
import StepOutCore

/// Everything Neo currently is. Reachable from any screen, because a build
/// you cannot see is a build you cannot plan around.
struct BuildSheet: View {

    let neo: Combatant
    let level: Int
    let depth: Int
    let owned: [Upgrade]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text(neo.name.uppercased())
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                Text("LEVEL \(level)  ·  DEPTH \(depth)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 28)

            HStack(spacing: 18) {
                stat("HP", "\(neo.currentHP)/\(neo.maxHP)")
                stat("ATK", "\(neo.attack)")
                stat("DEF", "\(neo.defense)")
                stat("SPD", "\(neo.speed)")
            }
            .padding(.vertical, 22)

            Divider().overlay(.white.opacity(0.15))

            if owned.isEmpty {
                Spacer()
                Text("Nothing recovered yet.")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(owned) { upgrade in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(upgrade.name.uppercased())
                                    .font(.system(size: 12, weight: .bold,
                                                  design: .monospaced))
                                Text(upgrade.detail)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(.white.opacity(0.05),
                                        in: .rect(cornerRadius: 10))
                        }
                    }
                    .padding(20)
                }
            }
        }
        .foregroundStyle(.white)
        .background(Color(red: 0.09, green: 0.07, blue: 0.10))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
        }
    }
}
