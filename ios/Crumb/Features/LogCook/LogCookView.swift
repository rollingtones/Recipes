import SwiftUI

struct LogCookView: View {
    let recipe: Recipe
    let onPosted: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var rating = 5
    @State private var wouldRemake = true
    @State private var workedAsWritten: Bool? = true
    @State private var actualTime: String = ""
    @State private var notes: String = ""
    @State private var submitting = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Your rating")
                            .font(.bodyEm)
                            .foregroundStyle(Theme.Palette.ink)
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(1...5, id: \.self) { i in
                                Image(systemName: i <= rating ? "star.fill" : "star")
                                    .foregroundStyle(Theme.Palette.ember)
                                    .font(.system(size: 22, weight: .semibold))
                                    .onTapGesture { rating = i }
                            }
                        }
                    }
                    Toggle("Would make again", isOn: $wouldRemake)
                        .tint(Theme.Palette.herb)
                    Picker("Worked as written", selection: Binding(
                        get: { workedAsWritten ?? true },
                        set: { workedAsWritten = $0 }
                    )) {
                        Text("As written").tag(true)
                        Text("Modified").tag(false)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Actual time") {
                    TextField("Minutes", text: $actualTime)
                        .keyboardType(.numberPad)
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 120)
                }

                if let err = errorMessage {
                    Section { Text(err).foregroundStyle(.red) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.Palette.paper)
            .navigationTitle("How was it?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(submitting ? "Posting…" : "Post") {
                        Task { await post() }
                    }
                    .disabled(submitting)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func post() async {
        submitting = true
        defer { submitting = false }
        let payload = APIClient.ReviewPayload(
            rating: rating,
            wouldRemake: wouldRemake,
            workedAsWritten: workedAsWritten,
            actualTimeMin: Int(actualTime),
            actualDifficulty: nil,
            notes: notes.isEmpty ? nil : notes
        )
        do {
            _ = try await APIClient.shared.postReview(recipeId: recipe.id, payload: payload)
            onPosted()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
