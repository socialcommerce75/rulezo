import SwiftUI

struct SettingsView: View {
    @Environment(\.theme) private var theme
    var onDismiss: () -> Void = {}

    @AppStorage("theme") private var selectedTheme = Theme.graphite
    @AppStorage("gridSize") private var gridSize = 5
    @AppStorage("gentleEncouragement") private var gentleEncouragement = true
    @AppStorage("celebrateCorrect") private var celebrateCorrect = false
    @AppStorage("showTimer") private var showTimer = false
    @AppStorage("reduceMotion") private var reduceMotion = false
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderDays") private var reminderDays = 127     // all 7 days bitmask
    @AppStorage("reminderPersonality") private var personality = "gentle"
    @AppStorage("appLanguage") private var appLanguage = "en"

    var onShowThinkingBehindGame: () -> Void = {}

    @State private var reminderTime = Calendar.current.date(
        bySettingHour: 9, minute: 0, second: 0, of: .now
    ) ?? .now
    @State private var feedbackExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        // Visual style
                        settingGroup("Visual style", note: "Your puzzle stays exactly as it was.") {
                            themeSelector
                        }
                        // Puzzle size
                        settingGroup("Puzzle size", note: "Affects difficulty and play time.") {
                            gridSizeSelector
                        }
                        // Options
                        card {
                            optionRow("Gentle encouragement",
                                      note: "Optional insights about the thinking skills you use.",
                                      binding: $gentleEncouragement)
                            rowDivider
                            optionRow("Celebrate correct entries",
                                      note: "Optional instant correctness feedback.",
                                      binding: $celebrateCorrect)
                            rowDivider
                            optionRow("Show timer",
                                      note: "No countdown, no time limit.",
                                      binding: $showTimer)
                            rowDivider
                            optionRow("Reduce motion",
                                      note: "Keep celebrations still.",
                                      binding: $reduceMotion)
                        }
                        // Language
                        card {
                            HStack {
                                Text("Language").font(.subheadline.weight(.semibold))
                                Spacer()
                                languageButtons
                            }
                        }
                        // Daily reminder — scrolled into focus when toggled on
                        reminderCard
                            .id("reminder")
                        // Thinking behind the game — opens top-level drawer
                        Button { onShowThinkingBehindGame() } label: {
                            HStack {
                                Text("The thinking behind the game")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(theme.text)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(theme.secondaryText)
                            }
                            .padding(14)
                            .modifier(Raised(radius: 16))
                        }
                        .buttonStyle(.plain)
                        // Share feedback — expands inline, scrolls into focus
                        expandable("Share an idea or frustration",
                                   isExpanded: $feedbackExpanded) {
                            FeedbackFormView()
                                .padding(.top, 8)
                        }
                        .id("feedback")
                    }
                    .padding(18)
                    .padding(.bottom, 12)
                }
                .onChange(of: feedbackExpanded) {
                    guard feedbackExpanded else { return }
                    // Defer scroll until DisclosureGroup has expanded and laid out
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.25))
                        withAnimation(.spring(duration: 0.4)) {
                            proxy.scrollTo("feedback", anchor: .top)
                        }
                    }
                }
                .onChange(of: reminderEnabled) {
                    guard reminderEnabled else { return }
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.15))
                        withAnimation(.spring(duration: 0.4)) {
                            proxy.scrollTo("reminder", anchor: .top)
                        }
                    }
                }
            }
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Make it yours").font(.title3.weight(.bold))
            Spacer()
            Button("Done") { onDismiss() }
                .font(.headline)
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 10)
    }

    // MARK: - Selectors

    private var themeSelector: some View {
        HStack(spacing: 8) {
            ForEach(Theme.allCases, id: \.self) { t in
                Button {
                    withAnimation(.spring(duration: 0.3)) { selectedTheme = t }
                } label: {
                    Text(t.settingsLabel)
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .padding(.horizontal, 2)
                }
                .buttonStyle(SoftButton(radius: 12, selected: selectedTheme == t))
            }
        }
    }

    private var gridSizeSelector: some View {
        HStack(spacing: 8) {
            ForEach([4, 5], id: \.self) { n in
                Button { gridSize = n } label: {
                    Text(verbatim: "\(n)×\(n)")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(SoftButton(radius: 12, selected: gridSize == n))
            }
        }
    }

    private var languageButtons: some View {
        HStack(spacing: 6) {
            ForEach(["EN", "ES"], id: \.self) { lang in
                Button { appLanguage = lang.lowercased() } label: {
                    Text(lang).font(.subheadline.weight(.bold)).frame(minWidth: 44, minHeight: 36)
                }
                .buttonStyle(SoftButton(radius: 10, selected: appLanguage.uppercased() == lang))
            }
        }
    }

    // MARK: - Daily reminder

    @ViewBuilder
    private var reminderCard: some View {
        card {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily reminder").font(.subheadline.weight(.semibold))
                    Text("A little moment of discovery, on your schedule.")
                        .font(.caption).foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Toggle("", isOn: $reminderEnabled.animation(.spring(duration: 0.3)))
                    .labelsHidden().tint(theme.accent)
            }

            if reminderEnabled {
                rowDivider
                // Time picker
                HStack {
                    Label("Reminder time", systemImage: "clock")
                        .font(.subheadline)
                    Spacer()
                    DatePicker("", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .colorScheme(theme.scheme)
                }
                rowDivider
                // Days
                VStack(alignment: .leading, spacing: 8) {
                    Text("Days").font(.caption).foregroundStyle(theme.secondaryText)
                    HStack(spacing: 4) {
                        ForEach(Array(["M","T","W","T","F","S","S"].enumerated()), id: \.offset) { i, label in
                            let on = (reminderDays >> i) & 1 == 1
                            Button { reminderDays ^= (1 << i) } label: {
                                Text(label).font(.caption.weight(.bold)).frame(width: 36, height: 36)
                            }
                            .buttonStyle(SoftButton(radius: 8, selected: on))
                        }
                    }
                }
                rowDivider
                // Personality
                HStack {
                    Text("Notification personality").font(.subheadline)
                    Spacer()
                    Picker("", selection: $personality) {
                        Text("Gentle encouragement").tag("gentle")
                        Text("Spark my curiosity").tag("curious")
                        Text("Challenge me").tag("challenge")
                    }
                    .pickerStyle(.menu)
                    .foregroundStyle(theme.accent)
                }
                rowDivider
                // Preview
                notificationPreview
                Button("Next example") {}
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accent)
                    .buttonStyle(.borderless)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var notificationPreview: some View {
        HStack(spacing: 10) {
            LogoMark(tile: 20)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(verbatim: "Rulezo").font(.caption.weight(.bold))
                    Spacer()
                    Text(verbatim: "9:00 AM").font(.caption2).foregroundStyle(theme.secondaryText)
                }
                Text("A little moment for your mind")
                    .font(.caption.weight(.semibold))
                Text("Take a break, breathe, and discover a new pattern.")
                    .font(.caption2).foregroundStyle(theme.secondaryText)
            }
        }
        .padding(10)
        .modifier(Raised(radius: 10))
    }

    // MARK: - Helpers

    private func settingGroup<C: View>(_ title: String, note: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.bold)).tracking(1.2).textCase(.uppercase)
                .foregroundStyle(theme.secondaryText)
            if let note {
                Text(note).font(.caption).foregroundStyle(theme.secondaryText)
            }
            VStack(spacing: 0) { content() }
                .padding(14)
                .modifier(Raised(radius: 16))
                .frame(maxWidth: .infinity)
        }
    }

    private func card<C: View>(@ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .padding(14)
            .modifier(Raised(radius: 16))
            .frame(maxWidth: .infinity)
    }

    private func optionRow(_ title: String, note: String, binding: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(note).font(.caption).foregroundStyle(theme.secondaryText)
            }
            Spacer()
            Toggle("", isOn: binding).labelsHidden().tint(theme.accent)
        }
        .padding(.vertical, 2)
    }

    private func expandable<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        let inner = content().padding(.top, 6)
        return DisclosureGroup(title) { inner }
            .font(.subheadline.weight(.semibold))
            .tint(theme.text)
            .padding(14)
            .modifier(Raised(radius: 16))
    }

    private func expandable<C: View>(_ title: String, isExpanded: Binding<Bool>, @ViewBuilder content: () -> C) -> some View {
        let inner = content().padding(.top, 6)
        return DisclosureGroup(title, isExpanded: isExpanded) { inner }
            .font(.subheadline.weight(.semibold))
            .tint(theme.text)
            .padding(14)
            .modifier(Raised(radius: 16))
    }

    private var rowDivider: some View {
        Divider().overlay(theme.text.opacity(0.08))
    }
}

#Preview {
    SettingsView()
        .environment(\.theme, .graphite)
}
