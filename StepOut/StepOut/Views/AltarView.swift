import SwiftUI
import StepOutCore

/// The altar screen. Both options are pure gain — the cost is that taking
/// one means not taking the other.
struct AltarView: View {

    let depth: Int
    let onChoose: (AltarChoice) -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("🔥").font(.system(size: 44))

            VStack(spacing: 8) {
                Text("AN ALTAR")
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                Text("You knew how to do this once.\nNow you know it again.")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 12) {
                ForEach(AltarChoice.allCases, id: \.self) { choice in
                    Button { onChoose(choice) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(choice.title.uppercased())
                                .font(.system(size: 14, weight: .bold,
                                              design: .monospaced))
                            Text(choice.detail)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.white.opacity(0.06), in: .rect(cornerRadius: 12))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(.white.opacity(0.12), lineWidth: 1)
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
}
