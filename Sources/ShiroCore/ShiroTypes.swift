import Foundation

public struct RGBAColor: Equatable, Hashable, Sendable {
    public let r: Double
    public let g: Double
    public let b: Double
    public let a: Double

    public init(r: Double, g: Double, b: Double, a: Double = 1.0) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(hex: UInt32, alpha: Double = 1.0) {
        self.r = Double((hex >> 16) & 0xFF) / 255.0
        self.g = Double((hex >> 8) & 0xFF) / 255.0
        self.b = Double(hex & 0xFF) / 255.0
        self.a = alpha
    }
}

public enum ShiroTheme: String, CaseIterable, Identifiable, Sendable {
    case cozyRoom
    case sakuraNight
    case tokyoRain
    case minimalOLED

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cozyRoom: return "Rahat Otaq (Divan)"
        case .sakuraNight: return "Sakura Gecəsi (Yapon)"
        case .tokyoRain: return "Yağışlı Tokio (Lo-fi)"
        case .minimalOLED: return "Saf Qara (Minimal OLED)"
        }
    }

    public var hasLoungeProp: Bool {
        self != .minimalOLED
    }

    public var loungePropName: String {
        switch self {
        case .cozyRoom: return "Divan"
        case .sakuraNight: return "Taxta skamya"
        case .tokyoRain: return "Pəncərə yastığı"
        case .minimalOLED: return "Dincəl"
        }
    }
}

public enum ShiroSpeedPreset: String, CaseIterable, Identifiable, Sendable {
    case slow
    case normal
    case fast

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .slow: return "Yavaş"
        case .normal: return "Normal"
        case .fast: return "Sürətli"
        }
    }

    public var multiplier: Double {
        switch self {
        case .slow: return 0.68
        case .normal: return 1.0
        case .fast: return 1.42
        }
    }
}

public enum TouchBarLayoutMode: String, CaseIterable, Identifiable, Sendable {
    case withControlStrip
    case fullWidth

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .withControlStrip: return "Control Strip ilə"
        case .fullWidth: return "Tam Genişlik"
        }
    }

    public var placementValue: Int {
        switch self {
        case .withControlStrip: return 0
        case .fullWidth: return 1
        }
    }
}

public enum FacingDirection: Int, Sendable {
    case left = -1
    case right = 1
}

public enum ShiroState: Equatable, Sendable {
    case walking
    case idle
    case sitting
    case walkingToSofa(targetActivity: SofaActivity)
    case loungingOnSofa
    case gamingOnSofa
    case sleeping
    case sleepingOnSofa
    case chasingSnack
    case eatingSnack
    case chasingBall
    case chasingPointer
    case petted
    case angry
    case sulking
    case jumping
    case surprised
}

public enum SofaActivity: Equatable, Sendable {
    case lounge
    case game
    case sleep
}

public enum ShiroExpression: Equatable, Sendable {
    case sleepyCalm      // Signature jitome half-lidded eyes from reference art
    case blink
    case happy           // Closed curved ^ ^ eyes + warm blush
    case eating          // Sparkly delighted eyes
    case angry           // Sharp annoyed brows + puffed pouty cheeks
    case sulking         // Sideways moody glance + tiny pout
    case surprised       // Wide round O_O eyes
    case sleeping        // Peaceful curved closed eyes
    case focusedGame     // Slightly focused screen-lit eyes
}

public enum SnackKind: String, CaseIterable, Sendable {
    case taiyaki
    case dango
    case strawberryMilk

    public var displayName: String {
        switch self {
        case .taiyaki: return "Taiyaki"
        case .dango: return "Dango"
        case .strawberryMilk: return "Çiyələkli süd"
        }
    }
}

public struct SnackItem: Equatable, Sendable {
    public let id: UUID
    public var x: Double
    public var y: Double
    public var vy: Double
    public var kind: SnackKind
    public var age: Double

    public init(
        id: UUID = UUID(),
        x: Double,
        y: Double = 19.0,
        vy: Double = 32.0,
        kind: SnackKind,
        age: Double = 0.0
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.vy = vy
        self.kind = kind
        self.age = age
    }
}

public struct YarnBall: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var rotation: Double
    public var age: Double
    public var colorHex: UInt32

    public init(
        x: Double,
        y: Double = 16.0,
        vx: Double = 120.0,
        vy: Double = 46.0,
        rotation: Double = 0.0,
        age: Double = 0.0,
        colorHex: UInt32 = 0xF7A8C4
    ) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.rotation = rotation
        self.age = age
        self.colorHex = colorHex
    }
}

public enum ParticleKind: Equatable, Sendable {
    case heart
    case angerMark      // Classic anime red cross vein 💢
    case sparkle
    case sleepZ
    case alert          // !
    case musicNote      // ♪ (when happily gaming or lounging)
    case gloomDots      // ... (when sulking)
    case sweatDrop      // Anime sweat/blush drop
    case crumb
    case dust
}

public struct ShiroParticle: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var age: Double
    public var lifetime: Double
    public var scale: Double
    public var kind: ParticleKind
    public var color: RGBAColor

    public var progress: Double {
        guard lifetime > 0 else { return 1.0 }
        return min(max(age / lifetime, 0.0), 1.0)
    }

    public init(
        x: Double,
        y: Double,
        vx: Double,
        vy: Double,
        age: Double = 0.0,
        lifetime: Double,
        scale: Double = 1.0,
        kind: ParticleKind,
        color: RGBAColor
    ) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.age = age
        self.lifetime = lifetime
        self.scale = scale
        self.kind = kind
        self.color = color
    }
}

public struct AmbientMote: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var size: Double
    public var phase: Double
    public var alpha: Double

    public init(x: Double, y: Double, vx: Double, vy: Double, size: Double, phase: Double, alpha: Double) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.size = size
        self.phase = phase
        self.alpha = alpha
    }
}

public struct SofaZone: Equatable, Sendable {
    public let centerX: Double
    public let width: Double
    public let seatY: Double

    public var minX: Double { centerX - width * 0.5 }
    public var maxX: Double { centerX + width * 0.5 }

    public func contains(x: Double, padding: Double = 6.0) -> Bool {
        x >= (minX - padding) && x <= (maxX + padding)
    }

    public init(centerX: Double, width: Double, seatY: Double) {
        self.centerX = centerX
        self.width = width
        self.seatY = seatY
    }
}

public enum ShiroSoundCue: Equatable, Sendable {
    case purrHappy
    case angryHmph
    case snackNom
    case softBoop
}

public struct ShiroStats: Equatable, Sendable {
    public var petsCount: Int = 0
    public var snacksEaten: Int = 0
    public var angerCount: Int = 0
    public var happiness: Double = 0.78 // 0.0 ... 1.0

    public func moodLabel(for state: ShiroState) -> String {
        switch state {
        case .angry:
            return "Əsəbidir! 💢"
        case .sulking:
            return "Küsübdür..."
        case .sleeping, .sleepingOnSofa:
            return "Yatır 💤"
        case .loungingOnSofa:
            return "Divanda dincəlir"
        case .gamingOnSofa:
            return "Oyun oynayır"
        case .petted:
            return "Xoşbəxtdir ♥"
        case .eatingSnack:
            return "Nuş edir!"
        default:
            switch happiness {
            case 0.85...: return "Çox sevinclidir"
            case 0.60..<0.85: return "Rahat və oynaq"
            case 0.35..<0.60: return "Sakit / Yuxulu"
            default: return "Bir az nazlıdır"
            }
        }
    }

    public init(petsCount: Int = 0, snacksEaten: Int = 0, angerCount: Int = 0, happiness: Double = 0.78) {
        self.petsCount = petsCount
        self.snacksEaten = snacksEaten
        self.angerCount = angerCount
        self.happiness = happiness
    }
}
