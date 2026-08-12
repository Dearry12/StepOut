import SwiftUI
import StepOutCore

struct UpgradeChoiceView: View {

    let level: Int
    let offer: [Upgrade]
    let onChoose: (Upgrade) -> Void

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 4) {
                Text("LEVEL \(level)")
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                Text("You harden.")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 50)

            Spacer()

            VStack(spacing: 12) {
                ForEach(offer) { upgrade in
                    Button { onChoose(upgrade) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(upgrade.name.uppercased())
                                    .font(.system(size: 15, weight: .bold,
                                                  design: .monospaced))
                                Spacer()
                                Text(upgrade.rarity.rawValue.uppercased())
                                    .font(.system(size: 10, weight: .semibold,
                                                  design: .monospaced))
                                    .foregroundStyle(color(for: upgrade.rarity))
                            }
                            Text(upgrade.detail)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.white.opacity(0.06), in: .rect(cornerRadius: 12))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(color(for: upgrade.rarity).opacity(0.4),
                                        lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .foregroundStyle(.white)
    }

    private func color(for rarity: UpgradeRarity) -> Color {
        switch rarity {
        case .common: .gray
        case .rare: .cyan
        case .legendary: .orange
        }
    }
}
