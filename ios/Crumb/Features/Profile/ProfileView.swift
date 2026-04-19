import SwiftUI

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var profile: UserProfile?
    @Published var errorMessage: String?

    let handle: String
    private let api = APIClient.shared

    init(handle: String) { self.handle = handle }

    func load() async {
        do { profile = try await api.profile(handle: handle) }
        catch { errorMessage = error.localizedDescription }
    }
}

struct ProfileView: View {
    @StateObject private var vm: ProfileViewModel
    @State private var selectedRecipeId: Int?

    init(handle: String) {
        _vm = StateObject(wrappedValue: ProfileViewModel(handle: handle))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.lg) {
                    if let p = vm.profile {
                        header(p)
                        stats(p)
                        Divider().background(Theme.Palette.rule).padding(.horizontal, Theme.Space.md)
                        reviewGrid(p)
                    } else {
                        ProgressView().padding(.top, 80).frame(maxWidth: .infinity)
                    }
                    Spacer(minLength: 100)
                }
            }
            .paperBackground()
            .navigationBarHidden(true)
            .task { await vm.load() }
            .sheet(item: $selectedRecipeId.toIdentifiable()) { box in
                RecipeDetailView(recipeId: box.id)
            }
        }
    }

    private func header(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Avatar(handle: p.handle, url: p.avatarUrl, size: 72)
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.displayName)
                        .font(.displayM)
                        .foregroundStyle(Theme.Palette.ink)
                    Text("@\(p.handle)")
                        .font(.bodyReg)
                        .foregroundStyle(Theme.Palette.inkSoft)
                }
                Spacer()
            }
            if let bio = p.bio, !bio.isEmpty {
                Text(bio)
                    .font(.bodyReg)
                    .foregroundStyle(Theme.Palette.ink)
            }
            HStack(spacing: Theme.Space.sm) {
                GhostButton(title: "Follow", icon: "plus") { }
                GhostButton(title: "Share", icon: "square.and.arrow.up") { }
            }
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private func stats(_ p: UserProfile) -> some View {
        HStack(spacing: Theme.Space.lg) {
            statCol("\(p.reviews?.count ?? 0)", "Cooked")
            Rectangle().fill(Theme.Palette.rule).frame(width: 0.5, height: 36)
            statCol(String(format: "%.1f", averageRating(p)), "Avg rating")
            Rectangle().fill(Theme.Palette.rule).frame(width: 0.5, height: 36)
            statCol("—", "Following")
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private func statCol(_ big: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(big).font(.displayS).foregroundStyle(Theme.Palette.ink)
            Text(label.uppercased())
                .font(.tag).kerning(1.2).foregroundStyle(Theme.Palette.inkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func averageRating(_ p: UserProfile) -> Double {
        guard let rs = p.reviews, !rs.isEmpty else { return 0 }
        return Double(rs.map(\.rating).reduce(0, +)) / Double(rs.count)
    }

    private func reviewGrid(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            SectionHeader(eyebrow: "Cook log", title: "What they've made")
                .padding(.horizontal, Theme.Space.md)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                      spacing: Theme.Space.md) {
                ForEach(p.reviews ?? []) { r in
                    Button { } label: { cookTile(r) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.Space.md)
        }
    }

    private func cookTile(_ r: Review) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            RemoteImage(url: r.heroImage)
                .aspectRatio(1.0, contentMode: .fill)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md))
            Text(r.recipeName ?? "Recipe")
                .font(.bodyEm)
                .foregroundStyle(Theme.Palette.ink)
                .lineLimit(2)
            HStack(spacing: 6) {
                StarRating(value: Double(r.rating), size: 11)
                if r.wouldRemake == 1 {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.Palette.ember)
                }
            }
        }
    }
}

// MARK: - Int identifier sheet helper

private struct IdentifiableID: Identifiable { let id: Int }
private extension Binding where Value == Int? {
    func toIdentifiable() -> Binding<IdentifiableID?> {
        Binding<IdentifiableID?>(
            get: { wrappedValue.map(IdentifiableID.init(id:)) },
            set: { wrappedValue = $0?.id }
        )
    }
}
