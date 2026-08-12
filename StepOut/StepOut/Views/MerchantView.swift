import SwiftUI
import StepOutCore

/// The merchant deals in health. There is no other currency down here.
struct MerchantView: View {

    let currentHP: Int
    let maxHP: Int
    let canAfford: (MerchantOffer) -> Bool
    let onBuy: (MerchantOffer) -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()

            Text("🏪").font(.system(size: 40))

            VStack(spacing: 8) {
                Text("SOMETHING TRADES HERE")
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                Text("It does not want shards.\nIt wants what keeps you standing.")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Text("\(currentHP) / \(maxHP)")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))

            Spacer()

            VStack(spacing: 12) {
                ForEach(MerchantOffer.allCases, id: \.self) { offer in
                                    let affordable = canAfford(offer)

                                    Button { onBuy(offer) } label: {
                                        HStack(alignment: .center, spacing: 14) {
                                            VStack(alignment: .leading, spacing: 5) {
                                                Text(offer.title.uppercased())
                                                    .font(.system(size: 14, weight: .bold,
                                                                  design: .monospaced))
                                                Text(affordable ? offer.gain
                                                                : "You cannot spare that much.")
                                                    .font(.system(size: 12, design: .monospaced))
                                                    .foregroundStyle(.secondary)
                                            }

                                            Spacer(minLength: 0)

                                            if offer.healthCost > 0 {
                                                VStack(spacing: 1) {
                                                    Text("−\(offer.healthCost)")
                                                        .font(.system(size: 19, weight: .bold,
                                                                      design: .monospaced))
                                                    Text("MAX HP")
                                                        .font(.system(size: 8, weight: .semibold,
                                                                      design: .monospaced))
                                                }
                                                .foregroundStyle(.red.opacity(0.85))
                                            }
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(16)
                                        .background(.white.opacity(affordable ? 0.06 : 0.02),
                                                    in: .rect(cornerRadius: 12))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(.white.opacity(0.12), lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!affordable)
                                    .opacity(affordable ? 1 : 0.4)
                                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .foregroundStyle(.white)
    }
}
