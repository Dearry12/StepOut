import SwiftUI

struct RunEndView: View {

    let escaped: Bool
    let depthReached: Int
    let shards: Int
    let onRestart: () -> Void

    /// Randomised on death. The dungeon is not impressed.
    private static let deathLines = [
        "What is left of you settles to the bottom.",
        "The dungeon does not celebrate. This is lunch.",
        "It will wake you again. It still wants a delver."
    ]

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text(escaped ? "YOU ARE OUT" : "DIGESTED")
                .font(.system(size: 30, weight: .bold, design: .monospaced))

            Text(escaped
                 ? "Depth 0."
                 : Self.deathLines.randomElement() ?? "")
                .font(.system(size: 14, design: .monospaced))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 6) {
                Text("Reached depth \(depthReached)")
                Text("\(shards) shards recovered")
            }
            .font(.system(size: 13, design: .monospaced))
            .foregroundStyle(.secondary)
            .padding(.top, 8)

            Spacer()

            Button("DESCEND AGAIN") { onRestart() }
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.white.opacity(0.1), in: .rect(cornerRadius: 12))
                .buttonStyle(.plain)
                .padding(.horizontal, 24)

            Spacer()
        }
        .foregroundStyle(.white)
    }
}
