import SwiftUI

@MainActor
final class FeedViewModel: ObservableObject {
    @Published var trending: [Recipe] = []
    @Published var topRated: [Recipe] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api = APIClient.shared

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let t = api.trending(limit: 12)
            async let r = api.topRated(limit: 12)
            trending = try await t
            topRated = try await r
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct FeedView: View {
    @StateObject private var vm = FeedViewModel()
    @State private var selected: Recipe?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    masthead

                    if let hero = vm.trending.first {
                        heroCard(hero)
                            .padding(.horizontal, Theme.Space.md)
                            .onTapGesture { selected = hero }
                    }

                    section(
                        eyebrow: "Trending this week",
                        title: "Viral from the feed",
                        recipes: Array(vm.trending.dropFirst())
                    )

                    section(
                        eyebrow: "Actually works",
                        title: "Top rated",
                        recipes: vm.topRated
                    )
                    .padding(.bottom, Theme.Space.xl)
                }
            }
            .paperBackground()
            .navigationBarHidden(true)
            .refreshable { await vm.load() }
            .task { await vm.load() }
            .sheet(item: $selected) { r in
                RecipeDetailView(recipeId: r.id)
            }
            .overlay(alignment: .bottom) {
                if let err = vm.errorMessage {
                    errorBanner(err)
                }
            }
        }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("CRUMB")
                .font(.system(size: 14, weight: .heavy, design: .serif))
                .kerning(6)
                .foregroundStyle(Theme.Palette.inkSoft)
            Text("Recipes, rated\nby people who made them.")
                .font(.displayXL)
                .foregroundStyle(Theme.Palette.ink)
                .lineSpacing(-4)
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private func section(eyebrow: String, title: String, recipes: [Recipe]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            SectionHeader(eyebrow: eyebrow, title: title)
                .padding(.horizontal, Theme.Space.md)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Theme.Space.md) {
                    ForEach(recipes) { r in
                        RecipeCard(recipe: r)
                            .frame(width: 280)
                            .onTapGesture { selected = r }
                    }
                }
                .padding(.horizontal, Theme.Space.md)
            }
        }
    }

    private func heroCard(_ r: Recipe) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(url: r.heroImage)
                .frame(height: 420)
                .clipped()

            LinearGradient(
                colors: [.clear, .clear, Theme.Palette.ink.opacity(0.85)],
                startPoint: .top, endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    PlatformIcon(platform: r.videoPlatform)
                    Spacer()
                    if let pct = r.remakePct.map(Int.init), r.reviewCount > 0 {
                        RemakeBadge(percent: pct)
                    }
                }

                Spacer(minLength: 220)

                HStack(spacing: Theme.Space.sm) {
                    ForEach(r.tags.prefix(3), id: \.self) { t in
                        Tag(text: t, tone: .herb)
                    }
                }

                Text(r.name)
                    .font(.displayL)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)

                HStack(spacing: 10) {
                    if let handle = r.creatorHandle {
                        Label("@\(handle)", systemImage: "person.crop.circle.fill")
                            .font(.caption1)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    if let time = r.claimedTimeMin {
                        Label("\(time) min", systemImage: "clock")
                            .font(.caption1)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Spacer()
                    if let avg = r.avgRating {
                        StarRating(value: avg, size: 13, tint: .white)
                    }
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
    }

    private func errorBanner(_ msg: String) -> some View {
        Text(msg)
            .font(.caption1)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Theme.Palette.ember, in: Capsule())
            .padding(.bottom, 24)
    }
}
