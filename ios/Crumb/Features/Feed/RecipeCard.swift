import SwiftUI

struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                RemoteImage(url: recipe.heroImage)
                    .frame(height: 300)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))

                PlatformIcon(platform: recipe.videoPlatform)
                    .padding(10)
            }

            VStack(alignment: .leading, spacing: 10) {
                if let cuisine = recipe.cuisine {
                    Text(cuisine.uppercased())
                        .font(.tag)
                        .kerning(1.5)
                        .foregroundStyle(Theme.Palette.inkMuted)
                        .padding(.top, 12)
                }

                Text(recipe.name)
                    .font(.displayM)
                    .foregroundStyle(Theme.Palette.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let handle = recipe.creatorHandle {
                    Text("@\(handle)")
                        .font(.caption1)
                        .foregroundStyle(Theme.Palette.inkSoft)
                }

                HStack(spacing: 10) {
                    if recipe.reviewCount > 0, let avg = recipe.avgRating {
                        HStack(spacing: 4) {
                            StarRating(value: avg, size: 12)
                            Text(String(format: "%.1f", avg))
                                .font(.caption1)
                                .foregroundStyle(Theme.Palette.ink)
                            Text("(\(recipe.reviewCount))")
                                .font(.caption1)
                                .foregroundStyle(Theme.Palette.inkMuted)
                        }
                    } else {
                        Text("No reviews yet")
                            .font(.caption1)
                            .foregroundStyle(Theme.Palette.inkMuted)
                    }
                    Spacer()
                    if let time = recipe.claimedTimeMin {
                        Label("\(time) min", systemImage: "clock")
                            .font(.caption1)
                            .foregroundStyle(Theme.Palette.inkSoft)
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
    }
}
