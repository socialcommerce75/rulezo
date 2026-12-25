import SwiftUI

struct HowToPlayView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                modalHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                VStack(spacing: 12) {
                    stepCard(
                        number: "1",
                        icon: "square.grid.3x3",
                        title: "Know the grid",
                        body: "Each number appears once in every row and column. A 4×4 board uses 1–4; a 5×5 board uses 1–5."
                    )
                    // Step 2 has an inline illustration
                    stepCardWithIllustration(
                        number: "2",
                        icon: "arrow.up.arrow.down",
                        title: "Find the pattern",
                        body: "Each card shows whether the next number must be higher (↑) or lower (↓)."
                    ) {
                        patternIllustration
                    }
                    stepCard(
                        number: "3",
                        icon: "rectangle.on.rectangle.angled",
                        title: "Match every card",
                        body: "Tap a card then an empty row slot — or choose the row first. Each card belongs to exactly one row."
                    )
                }
                .padding(.horizontal, 20)

                Spacer(minLength: 0)

                Button { dismiss() } label: {
                    Text("Let's play →")
                        .font(.headline)
                        .foregroundStyle(theme.onAccent)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(SoftButton(radius: 16, fill: theme.accent))
                .padding(.horizontal, 20)
                .padding(.bottom, max(geo.safeAreaInsets.bottom + 8, 24))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
        .presentationDetents(hSizeClass == .compact ? [.large] : [.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(theme.background)
        .presentationCornerRadius(28)
    }

    // MARK: - Header

    private var modalHeader: some View {
        HStack(alignment: .center) {
            HStack(spacing: 8) {
                LogoMark(tile: 20)
                VStack(alignment: .leading, spacing: 1) {
                    Text("How to play")
                        .font(.title3.weight(.bold))
                    Text("RULEZO")
                        .font(.caption2.weight(.heavy))
                        .tracking(1.5)
                        .foregroundStyle(theme.accent)
                }
            }
            Spacer()
            Button("Done") { dismiss() }
                .font(.headline)
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
        }
    }

    // MARK: - Step cards

    private func stepCard(number: String, icon: String, title: String, body: String) -> some View {
        stepRow(number: number, icon: icon, title: title, body: body, illustration: EmptyView())
    }

    private func stepCardWithIllustration<I: View>(
        number: String,
        icon: String,
        title: String,
        body: String,
        @ViewBuilder illustration: () -> I
    ) -> some View {
        stepRow(number: number, icon: icon, title: title, body: body, illustration: illustration())
    }

    private func stepRow<I: View>(number: String, icon: String, title: String, body: String, illustration: I) -> some View {
        HStack(alignment: .top, spacing: 14) {
            // Icon badge
            ZStack {
                Circle()
                    .fill(theme.accent.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text(verbatim: "\(number).")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(theme.accent)
                    Text(title)
                        .font(.subheadline.weight(.bold))
                }
                Text(body)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                illustration
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .modifier(Raised(radius: 16))
    }

    // MARK: - Pattern illustration (step 2)

    private var patternIllustration: some View {
        // Shows: [2] ↑ [4] ↓ [1] ↑ [3]  —  card: ↑↓↑
        let numbers = [2, 4, 1, 3]
        let rises   = [true, false, true]

        return HStack(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(numbers.indices, id: \.self) { i in
                    numberTile(numbers[i])
                    if i < rises.count {
                        arrowGlyph(rises[i])
                    }
                }
            }

            Spacer(minLength: 8)

            // Card chip showing the pattern
            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    ForEach(rises.indices, id: \.self) { i in
                        Image(systemName: rises[i] ? "arrow.up" : "arrow.down")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(rises[i] ? theme.accent : theme.text)
                    }
                }
                Text("CARD")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(theme.secondaryText)
                    .tracking(0.8)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(theme.accent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(theme.accent.opacity(0.35), lineWidth: 1)
            )
        }
    }

    private func numberTile(_ n: Int) -> some View {
        Text(verbatim: "\(n)")
            .font(.caption.weight(.heavy).monospacedDigit())
            .frame(width: 26, height: 26)
            .background(theme.surface.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(theme.text.opacity(0.08), lineWidth: 1))
    }

    private func arrowGlyph(_ rising: Bool) -> some View {
        Image(systemName: rising ? "arrow.up" : "arrow.down")
            .font(.system(size: 9, weight: .heavy))
            .foregroundStyle(rising ? theme.accent : theme.secondaryText)
            .frame(width: 16)
    }
}

#Preview {
    HowToPlayView()
        .environment(\.theme, .graphite)
}
