import SwiftUI

/// The push-your-luck decision. One screen, two buttons — the highest
/// impact-per-line feature in the design.
struct RiftView: View {

    let depth: Int
    let shards: Int
    let onTake: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            Text("A RIFT OPENS")
                .font(.system(size: 26, weight: .bold, design: .monospaced))

            VStack(spacing: 10) {
                Text("A warm draft opens beside you.\nIt offers the bottom, safely.")
                Text("Climbing on means there is no second offer.")
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 14, design: .monospaced))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)

            Spacer()

            VStack(spacing: 12) {
                Button(action: onTake) {
                    VStack(spacing: 4) {
                        Text("TAKE THE RIFT")
                            .font(.system(size: 14, weight: .bold,
                                          design: .monospaced))
                        Text("Keep \(shards) shards. Run ends.")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 12))
                }

                Button(action: onDecline) {
                    VStack(spacing: 4) {
                        Text("CLIMB ON")
                            .font(.system(size: 14, weight: .bold,
                                          design: .monospaced))
                        Text("Double on escape. Lose most on death.")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.orange.opacity(0.18), in: .rect(cornerRadius: 12))
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)

            Spacer()
        }
        .foregroundStyle(.white)
    }
}
