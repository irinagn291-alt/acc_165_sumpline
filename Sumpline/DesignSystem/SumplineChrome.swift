import SwiftUI

struct SumplineHeader: View {
    let caveName: String
    let banner: String
    let caves: [CaveRecord]
    let onPickCave: (UUID) -> Void
    let trailingTitle: String
    let trailingAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 12) {
                Menu {
                    ForEach(caves) { cave in
                        Button(cave.name) { onPickCave(cave.id) }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(caveName)
                            .font(SumplineFace.caveName())
                            .tracking(-0.5)
                            .foregroundStyle(SumplineInk.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(SumplineInk.chalk.opacity(0.45))
                    }
                }
                Spacer(minLength: 8)
                Button(action: trailingAction) {
                    Text(trailingTitle)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SumplineInk.wetDark)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(SumplineInk.limestone, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(trailingTitle)
            }
            Text(banner.uppercased())
                .font(SumplineFace.banner(12))
                .tracking(0.8)
                .foregroundStyle(SumplineInk.chalk.opacity(0.55))
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }
}

struct SumplineSegmentBar<Lens: Hashable & Identifiable>: View {
    let lenses: [Lens]
    let title: (Lens) -> String
    @Binding var selection: Lens

    var body: some View {
        HStack(spacing: 0) {
            ForEach(lenses) { lens in
                let active = lens == selection
                Button {
                    selection = lens
                } label: {
                    Text(title(lens))
                        .font(.system(size: 15, weight: active ? .bold : .semibold))
                        .foregroundStyle(active ? SumplineInk.limestone : SumplineInk.chalk.opacity(0.55))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(active ? SumplineInk.segmentEdge : Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.segment))
        .overlay(
            RoundedRectangle(cornerRadius: SumplineRadius.segment)
                .stroke(SumplineInk.segmentEdge, lineWidth: 1)
        )
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

struct SumplineReadout: View {
    struct Entry: Identifiable {
        let label: String
        let value: String
        var accent: Color = SumplineInk.limestone
        var id: String { label }
    }

    let entries: [Entry]

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(entries) { entry in
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.label.uppercased())
                        .font(SumplineFace.banner(9))
                        .tracking(0.7)
                        .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                    Text(entry.value)
                        .font(SumplineFace.figureBold(15))
                        .foregroundStyle(entry.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 20)
    }
}

struct SumplineNote: View {
    let headline: String
    let detail: String

    var body: some View {
        VStack(spacing: 8) {
            Text(headline)
                .font(SumplineFace.caveName(18))
                .foregroundStyle(SumplineInk.chalk)
            Text(detail)
                .font(SumplineFace.banner(12))
                .foregroundStyle(SumplineInk.chalk.opacity(0.55))
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}
