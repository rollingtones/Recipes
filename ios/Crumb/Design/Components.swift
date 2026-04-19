import SwiftUI

// MARK: - Tag pill

struct Tag: View {
    let text: String
    var tone: Tone = .neutral

    enum Tone { case neutral, herb, ember }

    var body: some View {
        Text(text.uppercased())
            .font(.tag)
            .kerning(0.6)
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background, in: Capsule())
    }

    private var foreground: Color {
        switch tone {
        case .neutral: return Theme.Palette.inkSoft
        case .herb:    return .white
        case .ember:   return .white
        }
    }
    private var background: Color {
        switch tone {
        case .neutral: return Theme.Palette.paperDeep
        case .herb:    return Theme.Palette.herb
        case .ember:   return Theme.Palette.ember
        }
    }
}

// MARK: - Star rating

struct StarRating: View {
    let value: Double
    var size: CGFloat = 14
    var tint: Color = Theme.Palette.ember

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                Image(systemName: fill(for: i))
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(tint)
            }
        }
    }

    private func fill(for i: Int) -> String {
        let v = value - Double(i)
        if v >= 0.75 { return "star.fill" }
        if v >= 0.25 { return "star.leadinghalf.filled" }
        return "star"
    }
}

// MARK: - Would-remake badge

struct RemakeBadge: View {
    let percent: Int
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill")
                .font(.system(size: 12, weight: .bold))
            Text("\(percent)% would remake")
                .font(.caption1)
        }
        .foregroundStyle(Theme.Palette.ember)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.Palette.ember.opacity(0.08), in: Capsule())
    }
}

// MARK: - Platform glyph

struct PlatformIcon: View {
    let platform: String?
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Theme.Palette.ink)
            .padding(8)
            .background(.ultraThinMaterial, in: Circle())
    }
    private var symbol: String {
        switch platform {
        case "tiktok":    return "music.note"
        case "instagram": return "camera"
        case "youtube":   return "play.rectangle.fill"
        default:          return "link"
        }
    }
}

// MARK: - Primary button

struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.bodyEm)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(Color.white)
            .background(Theme.Palette.herb, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
        }
        .buttonStyle(.plain)
    }
}

struct GhostButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.bodyEm)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(Theme.Palette.ink)
            .background(Theme.Palette.paperDeep, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.md)
                    .stroke(Theme.Palette.rule, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let eyebrow: String
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow.uppercased())
                .font(.tag)
                .kerning(1.5)
                .foregroundStyle(Theme.Palette.inkMuted)
            Text(title)
                .font(.displayL)
                .foregroundStyle(Theme.Palette.ink)
        }
    }
}

// MARK: - Remote image

struct RemoteImage: View {
    let url: String?
    var body: some View {
        AsyncImage(url: url.flatMap(URL.init(string:))) { phase in
            switch phase {
            case .empty:
                Theme.Palette.paperDeep
                    .overlay(ProgressView().tint(Theme.Palette.inkMuted))
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                Theme.Palette.paperDeep
                    .overlay(Image(systemName: "fork.knife")
                        .foregroundStyle(Theme.Palette.inkMuted)
                        .font(.largeTitle))
            @unknown default:
                Theme.Palette.paperDeep
            }
        }
    }
}

// MARK: - Avatar

struct Avatar: View {
    let handle: String?
    let url: String?
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            if let url, let u = URL(string: url) {
                AsyncImage(url: u) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    fallback
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.Palette.rule, lineWidth: 0.5))
    }

    private var fallback: some View {
        Theme.Palette.herbSoft
            .overlay(
                Text(initial)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(.white)
            )
    }

    private var initial: String {
        let h = handle ?? "?"
        return String(h.prefix(1)).uppercased()
    }
}
