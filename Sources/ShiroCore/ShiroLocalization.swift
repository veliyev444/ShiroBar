import Foundation

public enum ShiroLanguage: String, CaseIterable, Identifiable, Sendable {
    case en
    case az

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .en: return "English"
        case .az: return "Azərbaycanca"
        }
    }

    public static var systemDefault: ShiroLanguage {
        if let first = Locale.preferredLanguages.first?.lowercased(), first.hasPrefix("az") {
            return .az
        }
        return .en
    }
}

public enum ShiroL10n {
    public static func themeName(_ theme: ShiroTheme, lang: ShiroLanguage) -> String {
        switch (theme, lang) {
        case (.cozyRoom, .en): return "Cozy Room (Sofa)"
        case (.cozyRoom, .az): return "Rahat Otaq (Divan)"
        case (.sakuraNight, .en): return "Sakura Night (Japan)"
        case (.sakuraNight, .az): return "Sakura Gecəsi (Yapon)"
        case (.tokyoRain, .en): return "Rainy Tokyo (Lo-fi)"
        case (.tokyoRain, .az): return "Yağışlı Tokio (Lo-fi)"
        case (.minimalOLED, .en): return "Pure Black (Minimal OLED)"
        case (.minimalOLED, .az): return "Saf Qara (Minimal OLED)"
        }
    }

    public static func loungePropName(_ theme: ShiroTheme, lang: ShiroLanguage) -> String {
        switch (theme, lang) {
        case (.cozyRoom, .en): return "Sofa"
        case (.cozyRoom, .az): return "Divan"
        case (.sakuraNight, .en): return "Wooden Bench"
        case (.sakuraNight, .az): return "Taxta skamya"
        case (.tokyoRain, .en): return "Window Cushion"
        case (.tokyoRain, .az): return "Pəncərə yastığı"
        case (.minimalOLED, .en): return "Relax"
        case (.minimalOLED, .az): return "Dincəl"
        }
    }

    public static func speedName(_ speed: ShiroSpeedPreset, lang: ShiroLanguage) -> String {
        switch (speed, lang) {
        case (.slow, .en): return "Slow"
        case (.slow, .az): return "Yavaş"
        case (.normal, .en): return "Normal"
        case (.normal, .az): return "Normal"
        case (.fast, .en): return "Fast"
        case (.fast, .az): return "Sürətli"
        }
    }

    public static func layoutName(_ mode: TouchBarLayoutMode, lang: ShiroLanguage) -> String {
        switch (mode, lang) {
        case (.withControlStrip, .en): return "With Control Strip"
        case (.withControlStrip, .az): return "Control Strip ilə"
        case (.fullWidth, .en): return "Full Width"
        case (.fullWidth, .az): return "Tam Genişlik"
        }
    }

    public static func moodLabel(stats: ShiroStats, state: ShiroState, lang: ShiroLanguage) -> String {
        switch lang {
        case .az:
            return stats.moodLabel(for: state)
        case .en:
            switch state {
            case .angry: return "Grumpy! 💢"
            case .sulking: return "Sulking..."
            case .sleeping, .sleepingOnSofa: return "Sleeping 💤"
            case .loungingOnSofa: return "Lounging on sofa"
            case .gamingOnSofa: return "Playing handheld"
            case .petted: return "Happy ♥"
            case .eatingSnack: return "Munching snack!"
            default:
                switch stats.happiness {
                case 0.85...: return "Very happy"
                case 0.60..<0.85: return "Relaxed & playful"
                case 0.35..<0.60: return "Calm & sleepy"
                default: return "A bit moody"
                }
            }
        }
    }
}
