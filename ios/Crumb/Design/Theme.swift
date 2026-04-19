import SwiftUI

/// The design system for Crumb.
///
/// Palette: warm editorial — cream paper, ink, deep herb green, ember, clay.
/// Typography: New York serif for display, SF Pro for UI.
enum Theme {
    enum Palette {
        /// Warm off-white paper background.
        static let paper     = Color(red: 0.98, green: 0.96, blue: 0.92)
        static let paperDeep = Color(red: 0.96, green: 0.93, blue: 0.87)
        /// Rich ink for primary text.
        static let ink       = Color(red: 0.11, green: 0.10, blue: 0.09)
        static let inkSoft   = Color(red: 0.36, green: 0.34, blue: 0.31)
        static let inkMuted  = Color(red: 0.55, green: 0.52, blue: 0.48)
        /// Deep herb green — primary accent.
        static let herb      = Color(red: 0.18, green: 0.31, blue: 0.22)
        static let herbSoft  = Color(red: 0.36, green: 0.48, blue: 0.34)
        /// Warm clay — secondary accent for highlights and ratings.
        static let ember     = Color(red: 0.82, green: 0.38, blue: 0.22)
        static let clay      = Color(red: 0.76, green: 0.53, blue: 0.36)
        /// Hairline borders.
        static let rule      = Color(red: 0.88, green: 0.84, blue: 0.77)
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 14
        static let lg: CGFloat = 22
        static let xl: CGFloat = 32
    }

    enum Space {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 40
    }
}

// MARK: - Typography

extension Font {
    /// Editorial serif display (New York).
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static let displayXL = Font.display(42, weight: .semibold)
    static let displayL  = Font.display(32, weight: .semibold)
    static let displayM  = Font.display(24, weight: .semibold)
    static let displayS  = Font.display(18, weight: .medium)

    static let bodyReg   = Font.system(size: 16, weight: .regular)
    static let bodyEm    = Font.system(size: 16, weight: .medium)
    static let caption1  = Font.system(size: 13, weight: .medium)
    static let tag       = Font.system(size: 11, weight: .semibold)
}

// MARK: - View helpers

extension View {
    func paperBackground() -> some View {
        background(Theme.Palette.paper.ignoresSafeArea())
    }

    /// Soft, layered card shadow.
    func softCard(radius: CGFloat = Theme.Radius.lg) -> some View {
        self
            .background(Theme.Palette.paperDeep)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.Palette.rule, lineWidth: 0.5)
            )
            .shadow(color: Theme.Palette.ink.opacity(0.06), radius: 10, x: 0, y: 4)
    }
}
