import SwiftUI

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var query: String = ""
    @Published var results: [Recipe] = []
    @Published var isSearching = false

    private let api = APIClient.shared
    private var task: Task<Void, Never>?

    func debouncedSearch() {
        task?.cancel()
        let q = query
        task = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            if q.trimmingCharacters(in: .whitespaces).isEmpty {
                results = []
                return
            }
            isSearching = true
            defer { isSearching = false }
            do { results = try await api.search(q) } catch { results = [] }
        }
    }
}

struct SearchView: View {
    @StateObject private var vm = SearchViewModel()
    @State private var selected: Recipe?

    private let suggestedTags = ["viral", "under-30", "vegetarian", "korean", "pasta", "curry"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.lg) {
                    header

                    searchField

                    if vm.query.isEmpty {
                        browseSuggestions
                    } else {
                        resultsList
                    }
                }
                .padding(.bottom, 80)
            }
            .paperBackground()
            .navigationBarHidden(true)
            .sheet(item: $selected) { r in RecipeDetailView(recipeId: r.id) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("SEARCH")
                .font(.tag)
                .kerning(2)
                .foregroundStyle(Theme.Palette.inkMuted)
            Text("Find your next make.")
                .font(.displayL)
                .foregroundStyle(Theme.Palette.ink)
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.top, Theme.Space.lg)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.Palette.inkMuted)
            TextField("Chicken, pasta, viral…", text: $vm.query)
                .font(.bodyReg)
                .foregroundStyle(Theme.Palette.ink)
                .onChange(of: vm.query) { _, _ in vm.debouncedSearch() }
            if vm.isSearching { ProgressView().scaleEffect(0.7) }
            if !vm.query.isEmpty {
                Button { vm.query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Palette.inkMuted)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.Palette.paperDeep)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md).stroke(Theme.Palette.rule, lineWidth: 0.5))
        .padding(.horizontal, Theme.Space.md)
    }

    private var browseSuggestions: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            Text("POPULAR TAGS")
                .font(.tag).kerning(1.4)
                .foregroundStyle(Theme.Palette.inkMuted)
                .padding(.horizontal, Theme.Space.md)
            FlowRow(spacing: 8) {
                ForEach(suggestedTags, id: \.self) { t in
                    Button { vm.query = t; vm.debouncedSearch() } label: {
                        Tag(text: t, tone: .neutral)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.Space.md)
        }
    }

    private var resultsList: some View {
        VStack(spacing: Theme.Space.md) {
            ForEach(vm.results) { r in
                Button { selected = r } label: { resultRow(r) }
                    .buttonStyle(.plain)
            }
            if vm.results.isEmpty && !vm.isSearching {
                Text("No matches. Try a looser search.")
                    .font(.bodyReg)
                    .foregroundStyle(Theme.Palette.inkMuted)
                    .padding(.top, Theme.Space.lg)
            }
        }
        .padding(.horizontal, Theme.Space.md)
    }

    private func resultRow(_ r: Recipe) -> some View {
        HStack(spacing: 14) {
            RemoteImage(url: r.heroImage)
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm))
            VStack(alignment: .leading, spacing: 4) {
                Text(r.name).font(.displayS).foregroundStyle(Theme.Palette.ink).lineLimit(2)
                if let c = r.cuisine { Text(c).font(.caption1).foregroundStyle(Theme.Palette.inkMuted) }
                HStack(spacing: 8) {
                    if let avg = r.avgRating {
                        StarRating(value: avg, size: 11)
                        Text(String(format: "%.1f", avg))
                            .font(.caption1).foregroundStyle(Theme.Palette.ink)
                    }
                    if let t = r.claimedTimeMin {
                        Label("\(t)m", systemImage: "clock")
                            .font(.caption1).foregroundStyle(Theme.Palette.inkSoft)
                    }
                }
            }
            Spacer()
        }
        .padding(.vertical, 8)
    }
}

/// Minimal flow layout for tags.
struct FlowRow<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .center, spacing: spacing) {
            content
        }
        .lineLimit(1)
    }
}
