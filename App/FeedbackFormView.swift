import SwiftUI

/// Inline feedback form shown when the "Share an idea or frustration" row is expanded in Settings.
struct FeedbackFormView: View {
    @Environment(\.theme) private var theme

    // Persist draft across sessions
    @AppStorage("feedbackTopic")  private var savedTopic  = ""
    @AppStorage("feedbackDetail") private var savedDetail = ""

    @State private var selectedTopic: FeedbackTopic? = nil
    @State private var detail = ""
    @State private var saved  = false

    enum FeedbackTopic: String, CaseIterable, Identifiable {
        case frustrated = "Something frustrated me"
        case bug        = "Report a problem"
        case idea       = "I have an idea"
        case feature    = "Request a feature"
        var id: String { rawValue }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What would make Rulezo better for you?")
                .font(.subheadline)
                .foregroundStyle(theme.secondaryText)
                .padding(.top, 2)

            // Topic selector
            ForEach(FeedbackTopic.allCases) { topic in
                topicRow(topic)
            }

            // Detail field
            TextField("Optional detail", text: $detail, axis: .vertical)
                .font(.subheadline)
                .lineLimit(3...5)
                .padding(12)
                .background(theme.text.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.text.opacity(0.1), lineWidth: 1)
                )

            // Save button
            Button(action: saveDraft) {
                HStack(spacing: 6) {
                    if saved {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Draft saved")
                    } else {
                        Text("Save feedback draft")
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.onAccent)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(SoftButton(radius: 12, fill: saved ? Color(hex: 0x30D158) : theme.accent))
            .disabled(selectedTopic == nil && detail.trimmingCharacters(in: .whitespaces).isEmpty)
            .animation(.spring(duration: 0.25), value: saved)

            Text("Your draft stays here and is not sent anywhere.")
                .font(.caption2)
                .foregroundStyle(theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2)
        }
        .onAppear {
            selectedTopic = FeedbackTopic.allCases.first { $0.rawValue == savedTopic }
            detail = savedDetail
        }
    }

    // MARK: - Subviews

    private func topicRow(_ topic: FeedbackTopic) -> some View {
        let selected = selectedTopic == topic
        return Button {
            withAnimation(.spring(duration: 0.2)) {
                selectedTopic = selected ? nil : topic
            }
        } label: {
            HStack {
                Text(topic.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(theme.text)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? theme.accent : theme.secondaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(selected ? theme.accent.opacity(0.1) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(selected ? theme.accent.opacity(0.45) : theme.text.opacity(0.1), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.2), value: selected)
    }

    // MARK: - Actions

    private func saveDraft() {
        savedTopic  = selectedTopic?.rawValue ?? ""
        savedDetail = detail
        withAnimation(.spring(duration: 0.25)) { saved = true }
        Task {
            try? await Task.sleep(for: .seconds(2))
            await MainActor.run {
                withAnimation(.spring(duration: 0.25)) { saved = false }
            }
        }
    }
}
