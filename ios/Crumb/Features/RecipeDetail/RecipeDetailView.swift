import SwiftUI

@MainActor
final class RecipeDetailViewModel: ObservableObject {
    @Published var recipe: Recipe?
    @Published var isLoading = false
    @Published var errorMessage: String?

    let recipeId: Int
    private let api = APIClient.shared

    init(recipeId: Int) { self.recipeId = recipeId }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            recipe = try await api.recipe(id: recipeId)
        } catch { errorMessage = error.localizedDescription }
    }

    func toggleSave() async {
        do { _ = try await api.toggleSave(recipeId: recipeId) } catch {}
    }
}

struct RecipeDetailView: View {
    @StateObject private var vm: RecipeDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showLog = false

    init(recipeId: Int) {
        _vm = StateObject(wrappedValue: RecipeDetailViewModel(recipeId: recipeId))
    }

    var body: some View {
        ZStack {
            Theme.Palette.paper.ignoresSafeArea()

            if let r = vm.recipe {
                content(r)
            } else {
                ProgressView().tint(Theme.Palette.ink)
            }
        }
        .task { await vm.load() }
        .sheet(isPresented: $showLog) {
            if let r = vm.recipe {
                LogCookView(recipe: r) {
                    showLog = false
                    Task { await vm.load() }
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ r: Recipe) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                hero(r)
                verdict(r)
                meta(r)
                Divider().background(Theme.Palette.rule).padding(.vertical, Theme.Space.lg)
                ingredients(r)
                Divider().background(Theme.Palette.rule).padding(.vertical, Theme.Space.lg)
                instructions(r)
                Divider().background(Theme.Palette.rule).padding(.vertical, Theme.Space.lg)
                reviewsSection(r)
                Spacer(minLength: 120)
            }
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) { topBar(r) }
        .overlay(alignment: .bottom) { bottomBar(r) }
    }

    private func hero(_ r: Recipe) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(url: r.heroImage)
                .frame(height: 480)
                .clipped()

            LinearGradient(
                colors: [.clear, Theme.Palette.ink.opacity(0.75)],
                startPoint: .top, endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    ForEach(r.tags.prefix(3), id: \.self) { t in
                        Tag(text: t, tone: .herb)
                    }
                }
                Text(r.name)
                    .font(.displayXL)
                    .foregroundStyle(.white)
                    .lineSpacing(-2)
                if let desc = r.description, !desc.isEmpty {
                    Text(desc)
                        .font(.bodyReg)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(3)
                }
            }
            .padding(20)
            .padding(.bottom, 12)
        }
    }

    private func verdict(_ r: Recipe) -> some View {
        HStack(alignment: .top, spacing: Theme.Space.lg) {
            verdictStat(
                big: r.avgRating.map { String(format: "%.1f", $0) } ?? "—",
                label: "Average rating",
                footnote: "\(r.reviewCount) review\(r.reviewCount == 1 ? "" : "s")"
            )
            Rectangle().fill(Theme.Palette.rule).frame(width: 0.5)
            verdictStat(
                big: r.remakePct.map { "\(Int($0))%" } ?? "—",
                label: "Would remake",
                footnote: r.reviewCount > 0 ? "From home cooks" : "No makes yet"
            )
            Rectangle().fill(Theme.Palette.rule).frame(width: 0.5)
            verdictStat(
                big: r.claimedTimeMin.map { "\($0)" } ?? "—",
                label: "Minutes",
                footnote: r.claimedDifficulty?.capitalized ?? "Any skill"
            )
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private func verdictStat(big: String, label: String, footnote: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(big)
                .font(.displayL)
                .foregroundStyle(Theme.Palette.ink)
            Text(label.uppercased())
                .font(.tag)
                .kerning(1.2)
                .foregroundStyle(Theme.Palette.inkMuted)
            Text(footnote)
                .font(.caption1)
                .foregroundStyle(Theme.Palette.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func meta(_ r: Recipe) -> some View {
        HStack(spacing: Theme.Space.md) {
            if let handle = r.creatorHandle {
                HStack(spacing: 8) {
                    Avatar(handle: handle, url: nil, size: 28)
                    Text("@\(handle)").font(.caption1).foregroundStyle(Theme.Palette.ink)
                }
            }
            Spacer()
            if let link = r.videoUrl, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open source", systemImage: "arrow.up.right.square")
                        .font(.caption1)
                        .foregroundStyle(Theme.Palette.herb)
                }
            }
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.md)
    }

    private func ingredients(_ r: Recipe) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            SectionHeader(eyebrow: "What you need", title: "Ingredients")
            VStack(spacing: 0) {
                ForEach(Array(r.ingredients.enumerated()), id: \.element) { idx, ing in
                    HStack(alignment: .firstTextBaseline) {
                        Text(ing.name.capitalized)
                            .font(.bodyReg)
                            .foregroundStyle(Theme.Palette.ink)
                        Spacer()
                        Text("\(formatQuantity(ing.quantity)) \(ing.unit)")
                            .font(.bodyReg.monospacedDigit())
                            .foregroundStyle(Theme.Palette.inkSoft)
                    }
                    .padding(.vertical, 12)
                    if idx < r.ingredients.count - 1 {
                        Divider().background(Theme.Palette.rule)
                    }
                }
            }
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private func instructions(_ r: Recipe) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            SectionHeader(eyebrow: "How to make it", title: "Steps")
            Text(r.instructions ?? "")
                .font(.bodyReg)
                .foregroundStyle(Theme.Palette.ink)
                .lineSpacing(6)
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private func reviewsSection(_ r: Recipe) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            SectionHeader(eyebrow: "From cooks who made it", title: "Reviews")
            if let reviews = r.reviews, !reviews.isEmpty {
                ForEach(reviews) { rv in ReviewCard(review: rv) }
            } else {
                Text("Be the first to review this recipe.")
                    .font(.bodyReg)
                    .foregroundStyle(Theme.Palette.inkMuted)
                    .padding(.vertical, Theme.Space.md)
            }
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private func topBar(_ r: Recipe) -> some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.Palette.ink)
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial, in: Circle())
            }
            Spacer()
            Button { Task { await vm.toggleSave() } } label: {
                Image(systemName: "bookmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.Palette.ink)
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private func bottomBar(_ r: Recipe) -> some View {
        HStack(spacing: Theme.Space.sm) {
            GhostButton(title: "Shopping list", icon: "cart") { }
            PrimaryButton(title: "I made it", icon: "checkmark") { showLog = true }
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.vertical, Theme.Space.sm)
        .background(
            Theme.Palette.paper
                .opacity(0.95)
                .overlay(Divider().background(Theme.Palette.rule), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func formatQuantity(_ q: Double) -> String {
        if q.truncatingRemainder(dividingBy: 1) == 0 { return String(Int(q)) }
        return String(format: "%.2g", q)
    }
}

// MARK: - ReviewCard

struct ReviewCard: View {
    let review: Review

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Avatar(handle: review.handle, url: review.avatarUrl, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.displayName ?? review.handle ?? "")
                        .font(.bodyEm)
                        .foregroundStyle(Theme.Palette.ink)
                    if let h = review.handle {
                        Text("@\(h)").font(.caption1).foregroundStyle(Theme.Palette.inkMuted)
                    }
                }
                Spacer()
                StarRating(value: Double(review.rating))
            }

            if let notes = review.notes, !notes.isEmpty {
                Text(notes)
                    .font(.bodyReg)
                    .foregroundStyle(Theme.Palette.ink)
                    .lineSpacing(4)
            }

            HStack(spacing: 10) {
                if review.wouldRemake == 1 {
                    Tag(text: "Would remake", tone: .herb)
                } else {
                    Tag(text: "Wouldn't remake", tone: .ember)
                }
                if let t = review.actualTimeMin {
                    Tag(text: "\(t) min", tone: .neutral)
                }
                if review.workedAsWritten == 1 {
                    Tag(text: "Worked as written", tone: .neutral)
                } else if review.workedAsWritten == 0 {
                    Tag(text: "Modified", tone: .neutral)
                }
            }
        }
        .padding(Theme.Space.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Palette.paperDeep.opacity(0.5))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md)
                .stroke(Theme.Palette.rule, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}
