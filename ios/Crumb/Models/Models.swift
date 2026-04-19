import Foundation

struct Ingredient: Codable, Hashable, Identifiable {
    var id: String { "\(name)-\(quantity)-\(unit)" }
    let name: String
    let quantity: Double
    let unit: String
}

struct Recipe: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let description: String?
    let servings: Int?
    let instructions: String?
    let ingredients: [Ingredient]
    let creatorHandle: String?
    let videoUrl: String?
    let videoPlatform: String?
    let heroImage: String?
    let claimedTimeMin: Int?
    let claimedDifficulty: String?
    let cuisine: String?
    let tags: [String]
    let trendScore: Double?
    let avgRating: Double?
    let reviewCount: Int
    let remakePct: Double?
    let reviews: [Review]?

    enum CodingKeys: String, CodingKey {
        case id, name, description, servings, instructions, ingredients
        case creatorHandle    = "creator_handle"
        case videoUrl         = "video_url"
        case videoPlatform    = "video_platform"
        case heroImage        = "hero_image"
        case claimedTimeMin   = "claimed_time_min"
        case claimedDifficulty = "claimed_difficulty"
        case cuisine, tags
        case trendScore       = "trend_score"
        case avgRating        = "avg_rating"
        case reviewCount      = "review_count"
        case remakePct        = "remake_pct"
        case reviews
    }
}

struct Review: Codable, Identifiable, Hashable {
    let id: Int
    let rating: Int
    let wouldRemake: Int
    let workedAsWritten: Int?
    let actualTimeMin: Int?
    let actualDifficulty: String?
    let notes: String?
    let photoUrl: String?
    let createdAt: String?
    let handle: String?
    let displayName: String?
    let avatarUrl: String?
    let recipeName: String?
    let heroImage: String?

    enum CodingKeys: String, CodingKey {
        case id, rating, notes
        case wouldRemake      = "would_remake"
        case workedAsWritten  = "worked_as_written"
        case actualTimeMin    = "actual_time_min"
        case actualDifficulty = "actual_difficulty"
        case photoUrl         = "photo_url"
        case createdAt        = "created_at"
        case handle
        case displayName      = "display_name"
        case avatarUrl        = "avatar_url"
        case recipeName       = "recipe_name"
        case heroImage        = "hero_image"
    }
}

struct UserProfile: Codable, Identifiable {
    let id: Int
    let handle: String
    let displayName: String
    let avatarUrl: String?
    let bio: String?
    let reviews: [Review]?

    enum CodingKeys: String, CodingKey {
        case id, handle, bio, reviews
        case displayName = "display_name"
        case avatarUrl   = "avatar_url"
    }
}
