import SwiftUI

struct RootView: View {
    @State private var selection: Tab = .feed

    enum Tab: Hashable { case feed, search, add, profile }

    var body: some View {
        TabView(selection: $selection) {
            FeedView()
                .tabItem { Label("Feed", systemImage: "square.stack") }
                .tag(Tab.feed)

            SearchView()
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
                .tag(Tab.search)

            AddRecipeView()
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }
                .tag(Tab.add)

            ProfileView(handle: APIClient.shared.currentUserHandle)
                .tabItem { Label("You", systemImage: "person.crop.circle") }
                .tag(Tab.profile)
        }
        .tint(Theme.Palette.herb)
        .toolbarBackground(Theme.Palette.paper, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
