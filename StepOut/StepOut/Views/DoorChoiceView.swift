import SwiftUI
import StepOutCore

/// The floor screen. Contents are visible before choosing — that is what
/// turns a corridor into a decision.
struct DoorChoiceView: View {

    let depth: Int
    let zone: Zone
    let doors: [Door]
    let onChoose: (Door) -> Void

    var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 6) {
                Text("DEPTH \(depth)")
                    .font(.system(size: 34, weight: .bold, design: .monospaced))
                Text(zone.title.uppercased())
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Text(zone.line)
                .font(.system(size: 14, design: .monospaced))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            Spacer()

            HStack(spacing: 16) {
                ForEach(doors) { door in
                    Button { onChoose(door) } label: {
                        VStack(spacing: 12) {
                            Text(door.kind.icon).font(.system(size: 40))
                            Text(door.kind.label.uppercased())
                                .font(.system(size: 12, weight: .semibold,
                                              design: .monospaced))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 130)
                        .background(.white.opacity(0.06), in: .rect(cornerRadius: 14))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(.white.opacity(0.15), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .foregroundStyle(.white)
        .padding(.vertical, 60)
    }
}
