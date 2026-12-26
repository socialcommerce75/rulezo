import SwiftUI

/// Three-step interactive demo that walks through how to play Rulezo.
/// Mirrors the animated prototype in Rulezo_Animated_Tutorial.html.
struct DemoTutorialView: View {
    @Environment(\.theme) private var theme
    let onDismiss: () -> Void

    @State private var step = 0
    @State private var animTask: Task<Void, Never>?

    // Step 1 state: how many grid cells have been revealed
    @State private var revealedCount = 0

    // Step 2 state: arrows fade in after numbers appear
    @State private var arrowsVisible = false

    // Step 3 state: first card snaps into its row slot
    @State private var card0Placed = false

    // Measured content width — updated via background GeometryReader on first layout
    @State private var contentWidth: CGFloat = 335

    // A visually clean 4×4 demo grid (row-major)
    private let grid = [2, 4, 1, 3,  1, 3, 4, 2,  4, 2, 3, 1,  3, 1, 2, 4]

    // Sample row for step 2: 2 ↑ 4 ↓ 1 ↑ 3
    private let demoRow:     [Int]  = [2, 4, 1, 3]
    private let demoPattern: [Bool] = [true, false, true]  // ↑ ↓ ↑

    // Two cards for the step 3 matching demo
    private let demoCards: [[Bool]] = [
        [true, false, true],   // ↑ ↓ ↑
        [false, true, false]   // ↓ ↑ ↓
    ]

    // MARK: - Responsive sizing
    // Scale cells proportionally from an iPhone baseline (335pt → 48pt).
    // iPhone barely changes; iPad scales up significantly.
    private var cellSize: CGFloat {
        let scaled = contentWidth * (48.0 / 335.0)
        return max(44, min(scaled, 88))
    }
    private var cellGap: CGFloat  { max(5, cellSize * 0.1) }
    private var cellRadius: CGFloat { cellSize * 0.21 }
    private var arrowWidth: CGFloat { max(16, cellSize * 0.34) }
    private var cardArrowSize: CGFloat { max(11, cellSize * 0.22) }

    var body: some View {
        VStack(spacing: 0) {
            // Header row
            HStack {
                Text("How to Play")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(theme.text)
                Spacer()
                Button("Done") { onDismiss() }
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                    .buttonStyle(.borderless)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Step content (overlapping, opacity-switched for smooth cross-fade)
            ZStack(alignment: .top) {
                step1View
                    .opacity(step == 0 ? 1 : 0)
                    .allowsHitTesting(step == 0)
                step2View
                    .opacity(step == 1 ? 1 : 0)
                    .allowsHitTesting(step == 1)
                step3View
                    .opacity(step == 2 ? 1 : 0)
                    .allowsHitTesting(step == 2)
            }
            .frame(maxWidth: .infinity)
            .animation(.easeInOut(duration: 0.25), value: step)
            .padding(.horizontal, 20)
            // Measure the content width (after padding) via a background reader
            .background {
                GeometryReader { geo in
                    Color.clear
                        .preference(key: DemoContentWidthKey.self, value: geo.size.width)
                }
            }
            .onPreferenceChange(DemoContentWidthKey.self) { contentWidth = $0 }

            Spacer(minLength: 12)

            // Progress dots
            HStack(spacing: 8) {
                ForEach(0..<3) { i in
                    Circle()
                        .fill(i <= step ? theme.accent : theme.text.opacity(0.2))
                        .frame(width: 8, height: 8)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: step)
            .padding(.bottom, 14)

            // Forward button
            Button {
                if step < 2 {
                    withAnimation(.spring(duration: 0.35)) { step += 1 }
                } else {
                    onDismiss()
                }
            } label: {
                Text(step < 2 ? "Next →" : "Let's Play →")
                    .font(.headline)
                    .foregroundStyle(theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(SoftButton(radius: 14, fill: theme.accent))
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(theme.background)
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
        .onChange(of: step, initial: true) { _, newStep in
            triggerAnimation(step: newStep)
        }
    }

    // MARK: - Step 1: Fill the Grid

    private var step1View: some View {
        VStack(spacing: 18) {
            Label("Step 1 of 3", systemImage: "square.grid.2x2")
                .font(.caption.weight(.bold))
                .tracking(0.5)
                .foregroundStyle(theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Animated 4×4 mini-grid — cells fill width proportionally
            VStack(spacing: cellGap) {
                ForEach(0..<4, id: \.self) { r in
                    HStack(spacing: cellGap) {
                        ForEach(0..<4, id: \.self) { c in
                            let i = r * 4 + c
                            let val = revealedCount > i ? grid[i] : 0
                            Text(val > 0 ? "\(val)" : "·")
                                .font(.system(size: cellSize * 0.46, weight: .heavy, design: .rounded)
                                    .monospacedDigit())
                                .frame(width: cellSize, height: cellSize)
                                .modifier(Raised(radius: cellRadius))
                                .foregroundStyle(val > 0 ? (r == 0 ? theme.accent : theme.text) : theme.secondaryText)
                                .scaleEffect(val > 0 && i == revealedCount - 1 ? 1.12 : 1.0)
                                .animation(.spring(duration: 0.25), value: revealedCount)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Fill the Grid")
                    .font(.title2.weight(.heavy))
                Text("Each row uses every number from 1 to 4 exactly once — and so does each column. No number can appear twice in the same row or column.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Step 2: Follow the Arrows

    private var step2View: some View {
        VStack(spacing: 18) {
            Label("Step 2 of 3", systemImage: "arrow.up.arrow.down")
                .font(.caption.weight(.bold))
                .tracking(0.5)
                .foregroundStyle(theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 14) {
                // Sample row with animated arrows appearing between numbers
                HStack(spacing: 2) {
                    ForEach(demoRow.indices, id: \.self) { i in
                        Text("\(demoRow[i])")
                            .font(.system(size: cellSize * 0.46, weight: .heavy, design: .rounded)
                                .monospacedDigit())
                            .frame(width: cellSize, height: cellSize)
                            .modifier(Raised(radius: cellRadius))
                        if i < demoPattern.count {
                            Image(systemName: demoPattern[i] ? "arrow.up" : "arrow.down")
                                .font(.system(size: max(12, cellSize * 0.3), weight: .heavy, design: .rounded))
                                .foregroundStyle(demoPattern[i] ? theme.accent : theme.text)
                                .frame(width: arrowWidth)
                                .opacity(arrowsVisible ? 1 : 0)
                                .scaleEffect(arrowsVisible ? 1 : 0.4)
                                .animation(
                                    .spring(duration: 0.4).delay(Double(i) * 0.18),
                                    value: arrowsVisible
                                )
                        }
                    }
                }

                // The matching pattern card
                HStack(spacing: max(5, cellSize * 0.1)) {
                    ForEach(demoPattern.indices, id: \.self) { i in
                        Image(systemName: demoPattern[i] ? "arrow.up" : "arrow.down")
                            .font(.system(size: max(13, cellSize * 0.3), weight: .heavy, design: .rounded))
                            .foregroundStyle(demoPattern[i] ? theme.accent : theme.text)
                    }
                }
                .padding(.horizontal, max(14, cellSize * 0.22))
                .padding(.vertical, max(8, cellSize * 0.14))
                .modifier(Raised(radius: cellRadius))
                .opacity(arrowsVisible ? 1 : 0)
                .scaleEffect(arrowsVisible ? 1 : 0.85)
                .animation(.spring(duration: 0.5).delay(0.55), value: arrowsVisible)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Follow the Arrows")
                    .font(.title2.weight(.heavy))
                Text("Each arrow compares two adjacent numbers: ↑ means the right one is higher, ↓ means lower. With 4 numbers there are only 3 arrows — the first column has no arrow on its left, so you work it out from what fits the row and column rules.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Step 3: Match the Cards

    private var step3View: some View {
        VStack(spacing: 18) {
            Label("Step 3 of 3", systemImage: "square.on.square")
                .font(.caption.weight(.bold))
                .tracking(0.5)
                .foregroundStyle(theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: max(16, cellSize * 0.3)) {
                // Deck of two cards
                VStack(spacing: max(6, cellSize * 0.1)) {
                    Text("CARDS")
                        .font(.caption2.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(theme.secondaryText)
                    ForEach(demoCards.indices, id: \.self) { k in
                        HStack(spacing: max(4, cellSize * 0.08)) {
                            ForEach(demoCards[k].indices, id: \.self) { i in
                                Image(systemName: demoCards[k][i] ? "arrow.up" : "arrow.down")
                                    .font(.system(size: cardArrowSize, weight: .heavy, design: .rounded))
                                    .foregroundStyle(demoCards[k][i] ? theme.accent : theme.text)
                            }
                        }
                        .padding(.horizontal, max(12, cellSize * 0.18))
                        .padding(.vertical, max(8, cellSize * 0.14))
                        .modifier(Raised(radius: cellRadius))
                        .opacity(k == 0 && card0Placed ? 0.35 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: card0Placed)
                    }
                }

                // Direction indicator
                Image(systemName: "arrow.right")
                    .font(.system(size: max(16, cellSize * 0.3), weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent.opacity(card0Placed ? 0.25 : 1.0))
                    .animation(.easeInOut(duration: 0.3), value: card0Placed)

                // Row slots
                VStack(spacing: max(6, cellSize * 0.1)) {
                    Text("ROWS")
                        .font(.caption2.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(theme.secondaryText)
                    ForEach(0..<2, id: \.self) { r in
                        rowSlot(r)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Match the Cards")
                    .font(.title2.weight(.heavy))
                Text("The numbers in every row must follow its card's arrow pattern. Work in any order — fill numbers first then match the card, or pick the card first then fill numbers. Every card has exactly one matching row.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func rowSlot(_ r: Int) -> some View {
        let isFilled = r == 0 && card0Placed
        Group {
            if isFilled {
                HStack(spacing: max(4, cellSize * 0.08)) {
                    ForEach(demoCards[0].indices, id: \.self) { i in
                        Image(systemName: demoCards[0][i] ? "arrow.up" : "arrow.down")
                            .font(.system(size: cardArrowSize, weight: .heavy, design: .rounded))
                            .foregroundStyle(demoCards[0][i] ? theme.accent : theme.text)
                    }
                }
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "plus").font(.caption2)
                    Text("Match").font(.caption2)
                }
            }
        }
        .padding(.horizontal, max(12, cellSize * 0.18))
        .padding(.vertical, max(8, cellSize * 0.14))
        .frame(minWidth: max(70, cellSize * 1.2), minHeight: max(40, cellSize * 0.7))
        .modifier(Raised(radius: cellRadius))
        .overlay(
            Group {
                if !isFilled {
                    RoundedRectangle(cornerRadius: cellRadius, style: .continuous)
                        .strokeBorder(
                            style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])
                        )
                        .foregroundStyle(theme.secondaryText.opacity(0.55))
                }
            }
        )
        .animation(.spring(duration: 0.4), value: card0Placed)
    }

    // MARK: - Animation controller

    private func triggerAnimation(step: Int) {
        animTask?.cancel()
        switch step {
        case 0:
            revealedCount = 0
            animTask = Task { @MainActor in
                for i in 1...16 {
                    guard !Task.isCancelled else { return }
                    try? await Task.sleep(for: .milliseconds(130))
                    withAnimation { revealedCount = i }
                }
            }
        case 1:
            arrowsVisible = false
            animTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { return }
                withAnimation { arrowsVisible = true }
            }
        case 2:
            card0Placed = false
            animTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(900))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.5)) { card0Placed = true }
            }
        default: break
        }
    }
}

// MARK: - Preference key for measuring content width

private struct DemoContentWidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 335
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

#Preview {
    DemoTutorialView(onDismiss: {})
        .environment(\.theme, .graphite)
        .frame(height: 600)
}
