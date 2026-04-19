import SwiftUI

@MainActor
final class AddRecipeViewModel: ObservableObject {
    @Published var link: String = ""
    @Published var prompt: String = ""
    @Published var working = false
    @Published var errorMessage: String?
    @Published var importedRecipe: Recipe?

    private let api = APIClient.shared

    func extract() async {
        guard !link.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        working = true
        defer { working = false }
        do { importedRecipe = try await api.extract(url: link) }
        catch { errorMessage = error.localizedDescription }
    }

    func generate() async {
        guard !prompt.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        working = true
        defer { working = false }
        do { importedRecipe = try await api.generate(prompt: prompt) }
        catch { errorMessage = error.localizedDescription }
    }
}

struct AddRecipeView: View {
    @StateObject private var vm = AddRecipeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    header
                    pasteCard
                    orDivider
                    aiCard

                    if let r = vm.importedRecipe {
                        importedPreview(r)
                    }

                    if let err = vm.errorMessage {
                        Text(err)
                            .font(.caption1)
                            .foregroundStyle(Theme.Palette.ember)
                            .padding(.horizontal, Theme.Space.md)
                    }
                    Spacer(minLength: 100)
                }
            }
            .paperBackground()
            .navigationBarHidden(true)
            .sheet(item: $vm.importedRecipe) { r in
                RecipeDetailView(recipeId: r.id)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("ADD")
                .font(.tag).kerning(2)
                .foregroundStyle(Theme.Palette.inkMuted)
            Text("New recipe.")
                .font(.displayXL)
                .foregroundStyle(Theme.Palette.ink)
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private var pasteCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            Label {
                Text("Paste a video link").font(.displayS)
            } icon: {
                Image(systemName: "link")
                    .foregroundStyle(Theme.Palette.herb)
            }

            Text("TikTok, Instagram Reel, or YouTube Short. We'll extract the recipe.")
                .font(.caption1)
                .foregroundStyle(Theme.Palette.inkSoft)

            TextField("https://…", text: $vm.link)
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .padding(14)
                .background(Theme.Palette.paper)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.sm).stroke(Theme.Palette.rule))

            PrimaryButton(title: vm.working ? "Extracting…" : "Extract recipe",
                          icon: "sparkles") {
                Task { await vm.extract() }
            }
            .disabled(vm.working)
        }
        .padding(Theme.Space.md)
        .softCard()
        .padding(.horizontal, Theme.Space.md)
    }

    private var orDivider: some View {
        HStack {
            Rectangle().fill(Theme.Palette.rule).frame(height: 0.5)
            Text("OR").font(.tag).kerning(1.5).foregroundStyle(Theme.Palette.inkMuted)
            Rectangle().fill(Theme.Palette.rule).frame(height: 0.5)
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            Label {
                Text("Dream it up").font(.displayS)
            } icon: {
                Image(systemName: "wand.and.stars")
                    .foregroundStyle(Theme.Palette.ember)
            }
            Text("Describe what you want. Claude drafts the recipe.")
                .font(.caption1)
                .foregroundStyle(Theme.Palette.inkSoft)

            TextField("Thai green curry with shrimp…", text: $vm.prompt, axis: .vertical)
                .lineLimit(3...5)
                .padding(14)
                .background(Theme.Palette.paper)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.sm).stroke(Theme.Palette.rule))

            GhostButton(title: vm.working ? "Generating…" : "Generate with AI",
                        icon: "wand.and.stars") {
                Task { await vm.generate() }
            }
            .disabled(vm.working)
        }
        .padding(Theme.Space.md)
        .softCard()
        .padding(.horizontal, Theme.Space.md)
    }

    private func importedPreview(_ r: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("IMPORTED")
                .font(.tag).kerning(1.5)
                .foregroundStyle(Theme.Palette.herb)
            RecipeCard(recipe: r)
                .onTapGesture { vm.importedRecipe = r }
        }
        .padding(.horizontal, Theme.Space.md)
    }
}
