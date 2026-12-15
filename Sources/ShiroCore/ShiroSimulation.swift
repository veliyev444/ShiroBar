import Foundation

public final class ShiroSimulation {
    // MARK: - Configuration

    public var theme: ShiroTheme = .cozyRoom {
        didSet {
            if oldValue != theme {
                rebuildAmbientMotes()
                if !theme.hasLoungeProp && isOnSofa {
                    enterState(.idle, duration: 1.2)
                }
            }
        }
    }

    public var speedPreset: ShiroSpeedPreset = .normal
    public var autoSleepEnabled: Bool = true
    public var onSoundCue: ((ShiroSoundCue) -> Void)?

    // MARK: - Stage Metrics

    public private(set) var stageWidth: Double = 685.0
    public let stageHeight: Double = 30.0
    public let groundY: Double = 2.0
    public let edgePadding: Double = 18.0

    public var sofaZone: SofaZone? {
        guard theme.hasLoungeProp else { return nil }
        let width: Double = 58.0
        let center = max(width * 0.5 + 22.0, min(stageWidth * 0.22, stageWidth - width * 0.5 - 40.0))
        let seatY: Double = (theme == .cozyRoom) ? 6.5 : 5.5
        return SofaZone(centerX: center, width: width, seatY: seatY)
    }

    // MARK: - Shiro Physical & Emotional State

    public private(set) var x: Double = 280.0
    public private(set) var jumpY: Double = 0.0
    public private(set) var jumpVelocity: Double = 0.0
    public private(set) var facing: FacingDirection = .right
    public private(set) var state: ShiroState = .walking
    public private(set) var stats: ShiroStats = ShiroStats()
    public private(set) var activeEatingSnack: SnackKind?

    public var isOnSofa: Bool {
        switch state {
        case .loungingOnSofa, .gamingOnSofa, .sleepingOnSofa:
            return true
        default:
            return false
        }
    }

    public var isLyingDown: Bool {
        switch state {
        case .loungingOnSofa, .sleeping, .sleepingOnSofa:
            return true
        default:
            return false
        }
    }

    public var isSitting: Bool {
        switch state {
        case .sitting, .gamingOnSofa, .sulking:
            return true
        default:
            return false
        }
    }

    public var isMoving: Bool {
        switch state {
        case .walking, .walkingToSofa, .chasingSnack, .chasingBall:
            return true
        case .chasingPointer:
            if let px = pointerX {
                return abs(px - x) > 13.0
            }
            return false
        default:
            return false
        }
    }

    public var isRunning: Bool {
        switch state {
        case .chasingSnack, .chasingBall:
            return true
        case .chasingPointer:
            if let px = pointerX {
                return abs(px - x) > 22.0
            }
            return false
        default:
            return false
        }
    }

    public var expression: ShiroExpression {
        switch state {
        case .angry:
            return .angry
        case .sulking:
            return .sulking
        case .sleeping, .sleepingOnSofa:
            return .sleeping
        case .petted:
            return .happy
        case .eatingSnack:
            return .eating
        case .surprised, .jumping:
            return .surprised
        case .gamingOnSofa:
            return isBlinking ? .blink : .focusedGame
        case .chasingPointer:
            if let px = pointerX, abs(px - x) <= 13.0 {
                return .happy
            }
            return isBlinking ? .blink : .sleepyCalm
        default:
            return isBlinking ? .blink : .sleepyCalm
        }
    }

    // Smooth continuous animation parameters read by renderer
    public private(set) var elapsedTime: Double = 0.0
    public private(set) var walkCyclePhase: Double = 0.0
    public private(set) var tailPhase: Double = 0.0
    public private(set) var earTwitchAmount: Double = 0.0
    public private(set) var angerShakeX: Double = 0.0

    // MARK: - Interactive Entities

    public private(set) var snacks: [SnackItem] = []
    public private(set) var ball: YarnBall?
    public private(set) var particles: [ShiroParticle] = []
    public private(set) var ambientMotes: [AmbientMote] = []
    public private(set) var pointerX: Double?
    public private(set) var pointerActive: Bool = false

    // MARK: - Internals

    private var stateTimer: Double = 0.0
    private var stateDuration: Double = 4.5
    private var blinkTimer: Double = 2.8
    private var isBlinking: Bool = false
    private var earTwitchTimer: Double = 3.5
    private var idleSinceInteraction: Double = 0.0
    private var sleepParticleTimer: Double = 0.0
    private var dustTimer: Double = 0.0
    private var emotionParticleTimer: Double = 0.0
    private var nextSnackIndex: Int = 0
    private var recentPokeTimes: [Double] = []
    private var rngState: UInt64

    private let baseWalkSpeed: Double = 42.0
    private let baseRunSpeed: Double = 114.0

    public init(
        theme: ShiroTheme = .cozyRoom,
        stageWidth: Double = 685.0,
        seed: UInt64? = nil
    ) {
        self.theme = theme
        self.stageWidth = max(160.0, stageWidth)
        self.x = max(edgePadding, min(self.stageWidth * 0.48, self.stageWidth - edgePadding))
        self.rngState = seed ?? UInt64.random(in: 1...UInt64.max)
        self.stateDuration = randomDouble(in: 3.5...6.5)
        rebuildAmbientMotes()
    }

    // MARK: - Stage Sizing

    public func updateStageWidth(_ newWidth: Double) {
        let clamped = max(160.0, newWidth)
        guard abs(clamped - stageWidth) > 0.5 else { return }
        stageWidth = clamped
        x = clampX(x)
        if isOnSofa, let sofa = sofaZone {
            x = sofa.centerX
        }
        for i in snacks.indices {
            snacks[i].x = clampX(snacks[i].x)
        }
        if var b = ball {
            b.x = clampX(b.x)
            ball = b
        }
        if let px = pointerX {
            pointerX = clampX(px)
        }
        rebuildAmbientMotes()
    }

    // MARK: - User Interactions

    /// Handles a tap/poke on the Touch Bar at horizontal coordinate `tapX`.
    public func handleTap(at tapX: Double) {
        let clampedX = clampX(tapX)
        idleSinceInteraction = 0.0

        // 1. Tap directly on Shiro
        if abs(clampedX - x) <= 23.0 {
            handleTapOnShiro()
            return
        }

        // 2. Tap on the Sofa/Bench prop -> call Shiro over to relax!
        if let sofa = sofaZone, sofa.contains(x: clampedX), !isOnSofa {
            sendToSofa(activity: randomDouble(in: 0...1) < 0.5 ? .lounge : .game)
            return
        }

        // 3. Tap empty space -> drop a Japanese snack!
        dropSnack(at: clampedX)
    }

    private func handleTapOnShiro() {
        // Record poke timestamps inside rolling 2.4s window
        recentPokeTimes.append(elapsedTime)
        recentPokeTimes = recentPokeTimes.filter { elapsedTime - $0 <= 2.4 }

        // Waking Shiro abruptly from sleep makes her grumpy/angry!
        if state == .sleeping || state == .sleepingOnSofa {
            triggerAngry(reasonSleepInterrupt: true)
            return
        }

        // Poking 3+ times quickly triggers anime tsundere anger!
        if recentPokeTimes.count >= 3 && state != .angry {
            recentPokeTimes.removeAll()
            triggerAngry(reasonSleepInterrupt: false)
            return
        }

        // If already angry, poking again just keeps her huffy; gentle stroking calms her
        if state == .angry {
            stateTimer = min(stateTimer, 0.4)
            emitAngerMark()
            onSoundCue?(.angryHmph)
            return
        }

        // If sulking, a gentle tap cheers her up!
        if state == .sulking {
            petShiro(gentleReconcile: true, clearPokes: true)
            return
        }

        petShiro(gentleReconcile: false, clearPokes: false)
    }

    /// Handles dragging finger / cursor along Touch Bar.
    public func handlePointerMove(to posX: Double) {
        let clampedX = clampX(posX)
        idleSinceInteraction = 0.0
        pointerX = clampedX
        pointerActive = true

        let dist = abs(clampedX - x)
        if dist <= 19.0 {
            // Gentle headpatting / stroking over Shiro soothes anger, sulking, and makes her purr!
            recentPokeTimes.removeAll()
            if state == .angry || state == .sulking {
                petShiro(gentleReconcile: true)
            } else if state == .sleeping || state == .sleepingOnSofa {
                // Soft stroke wakes gently without anger!
                enterState(.petted, duration: 1.4)
                stats.petsCount += 1
                stats.happiness = min(1.0, stats.happiness + 0.06)
                emitBurst(kind: .heart, count: 2, color: RGBAColor(hex: 0xFF8FB1))
            } else if state != .petted && state != .jumping {
                enterState(.petted, duration: 1.0)
                stats.petsCount += 1
                stats.happiness = min(1.0, stats.happiness + 0.04)
            } else if state == .petted {
                stateTimer = 0.0
            }
        } else if state != .jumping && state != .angry {
            if state == .sleeping || state == .sleepingOnSofa || isOnSofa {
                // Hop off sofa eagerly to chase finger!
                jumpVelocity = 34.0
            }
            if state != .chasingPointer {
                emitParticle(kind: .alert, x: x, y: 23.0, vx: 0, vy: 10, lifetime: 0.42, color: RGBAColor(hex: 0xFFE382))
            }
            enterState(.chasingPointer, duration: 12.0)
        }
    }

    public func handlePointerEnd() {
        pointerActive = false
        pointerX = nil
        if state == .chasingPointer {
            enterState(.idle, duration: randomDouble(in: 1.2...2.4))
        }
    }

    // MARK: - Explicit Actions (Menu / Preview / Touch)

    public func petShiro(gentleReconcile: Bool = false, clearPokes: Bool = true) {
        idleSinceInteraction = 0.0
        if clearPokes {
            recentPokeTimes.removeAll()
        }
        if state == .sleeping || state == .sleepingOnSofa {
            wakeUpGently()
        }
        stats.petsCount += 1
        stats.happiness = min(1.0, stats.happiness + (gentleReconcile ? 0.14 : 0.08))
        enterState(.petted, duration: gentleReconcile ? 1.9 : 1.55)
        if jumpY <= 0.1 && !isOnSofa {
            jumpVelocity = 38.0
        }
        emitBurst(kind: .heart, count: gentleReconcile ? 4 : 3, color: RGBAColor(hex: 0xFF8FB1))
        onSoundCue?(.purrHappy)
    }

    public func triggerAngry(reasonSleepInterrupt: Bool = false) {
        idleSinceInteraction = 0.0
        stats.angerCount += 1
        stats.happiness = max(0.25, stats.happiness - 0.10)
        if isOnSofa {
            // Hops off sofa indignantly!
            jumpVelocity = 42.0
        } else if jumpY <= 0.1 {
            jumpVelocity = 34.0
        }
        enterState(.angry, duration: reasonSleepInterrupt ? 2.5 : 2.2)
        emitAngerMark()
        onSoundCue?(.angryHmph)
    }

    public func triggerJump() {
        idleSinceInteraction = 0.0
        if state == .sleeping || state == .sleepingOnSofa {
            wakeUpGently()
        }
        enterState(.jumping, duration: 0.65)
        jumpVelocity = 68.0
        stats.happiness = min(1.0, stats.happiness + 0.05)
        emitBurst(kind: .sparkle, count: 4, color: RGBAColor(hex: 0xFFE382))
        onSoundCue?(.softBoop)
    }

    public func sendToSofa(activity: SofaActivity = .lounge) {
        idleSinceInteraction = 0.0
        guard let sofa = sofaZone else {
            // Minimal mode has no sofa -> cozy sit or sleep right in place
            if activity == .sleep {
                enterState(.sleeping, duration: 9999.0)
            } else {
                enterState(.sitting, duration: 6.0)
            }
            return
        }
        if abs(x - sofa.centerX) <= 10.0 {
            enterSofaActivity(activity, sofa: sofa)
        } else {
            enterState(.walkingToSofa(targetActivity: activity), duration: 14.0)
        }
    }

    public func dropSnack(at targetX: Double? = nil, kind: SnackKind? = nil) {
        idleSinceInteraction = 0.0
        let chosenKind: SnackKind
        if let kind {
            chosenKind = kind
        } else {
            let all = SnackKind.allCases
            chosenKind = all[nextSnackIndex % all.count]
            nextSnackIndex += 1
        }

        let sx: Double
        if let targetX {
            sx = clampX(targetX)
        } else {
            let goRight = x < stageWidth * 0.5
            let offset = randomDouble(in: 78.0...175.0)
            sx = clampX(goRight ? (x + offset) : (x - offset))
        }

        if snacks.count >= 4 {
            snacks.removeFirst()
        }
        snacks.append(SnackItem(x: sx, y: 19.0, vy: 28.0, kind: chosenKind))

        // Snacks immediately cheer her up even if angry/sulking!
        if state == .angry || state == .sulking || state == .sleeping || state == .sleepingOnSofa {
            recentPokeTimes.removeAll()
            jumpVelocity = 34.0
        }
        emitParticle(kind: .alert, x: x, y: 23.0, vx: 0, vy: 12, lifetime: 0.45, color: RGBAColor(hex: 0xFFE382))
        if state != .chasingPointer {
            enterState(.chasingSnack, duration: 14.0)
        }
    }

    public func throwYarnBall() {
        idleSinceInteraction = 0.0
        let fromLeft = x > stageWidth * 0.5
        let startX = fromLeft ? (edgePadding + 6.0) : (stageWidth - edgePadding - 6.0)
        let vx = fromLeft ? randomDouble(in: 122.0...160.0) : -randomDouble(in: 122.0...160.0)
        let colors: [UInt32] = [0xF7A8C4, 0x99D9FF, 0xFFE382, 0xC9A8FF]
        let chosen = colors[Int(nextRandomUInt64() % UInt64(colors.count))]
        ball = YarnBall(x: startX, y: 16.0, vx: vx, vy: 44.0, colorHex: chosen)

        if state == .sleeping || state == .sleepingOnSofa || state == .angry || state == .sulking {
            recentPokeTimes.removeAll()
            jumpVelocity = 34.0
        }
        emitParticle(kind: .alert, x: x, y: 23.0, vx: 0, vy: 12, lifetime: 0.45, color: RGBAColor(hex: chosen))
        enterState(.chasingBall, duration: 15.0)
    }

    public func toggleSleep() {
        idleSinceInteraction = 0.0
        if state == .sleeping || state == .sleepingOnSofa {
            wakeUpGently()
        } else if sofaZone != nil {
            sendToSofa(activity: .sleep)
        } else {
            enterState(.sleeping, duration: 9999.0)
            sleepParticleTimer = 0.35
        }
    }

    public func wakeUpGently() {
        idleSinceInteraction = 0.0
        recentPokeTimes.removeAll()
        enterState(.idle, duration: 1.0)
    }

    // MARK: - Main Simulation Tick

    public func tick(dt rawDt: Double) {
        let dt = min(max(rawDt, 0.0), 0.1)
        guard dt > 0 else { return }

        elapsedTime += dt
        stateTimer += dt
        idleSinceInteraction += dt

        // Very gentle ambient happiness drift toward calm baseline
        stats.happiness = max(0.38, stats.happiness - dt * 0.00025)

        updateSecondaryMotion(dt: dt)
        updateJumpPhysics(dt: dt)
        updateSnacks(dt: dt)
        updateBall(dt: dt)
        updateParticles(dt: dt)
        updateAmbientMotes(dt: dt)
        updateBlinkingAndEars(dt: dt)
        updateBehavior(dt: dt)
    }

    // MARK: - Secondary Animation Signals

    private func updateSecondaryMotion(dt: Double) {
        let mult = speedPreset.multiplier
        if isRunning {
            walkCyclePhase += dt * 13.5 * mult
            tailPhase += dt * 9.5
        } else if isMoving {
            walkCyclePhase += dt * 7.8 * mult
            tailPhase += dt * 4.5
        } else if state == .angry {
            tailPhase += dt * 16.0
        } else if state == .petted || state == .eatingSnack {
            tailPhase += dt * 8.5
        } else if state == .sleeping || state == .sleepingOnSofa {
            tailPhase += dt * 1.4
        } else {
            tailPhase += dt * 2.8
        }

        if state == .angry {
            let decay = max(0.0, 1.0 - stateTimer / 0.8)
            angerShakeX = sin(elapsedTime * 55.0) * 1.4 * decay
        } else {
            angerShakeX = 0.0
        }
    }

    private func updateJumpPhysics(dt: Double) {
        if jumpY > 0.0 || jumpVelocity > 0.0 {
            jumpY += jumpVelocity * dt
            jumpVelocity -= 235.0 * dt
            if jumpY <= 0.0 {
                jumpY = 0.0
                jumpVelocity = 0.0
            }
        }
    }

    private func updateSnacks(dt: Double) {
        for i in snacks.indices {
            snacks[i].age += dt
            if snacks[i].y > groundY || snacks[i].vy > 0 {
                snacks[i].y += snacks[i].vy * dt
                snacks[i].vy -= 210.0 * dt
                if snacks[i].y <= groundY {
                    snacks[i].y = groundY
                    snacks[i].vy = abs(snacks[i].vy) > 26.0 ? -snacks[i].vy * 0.30 : 0.0
                }
            }
        }
    }

    private func updateBall(dt: Double) {
        guard var b = ball else { return }
        b.age += dt
        b.x += b.vx * dt
        b.y += b.vy * dt
        b.vy -= 190.0 * dt
        b.rotation += b.vx * dt * 0.16

        if b.y <= groundY + 3.0 {
            b.y = groundY + 3.0
            if abs(b.vy) > 16.0 {
                b.vy = -b.vy * 0.72
            } else {
                b.vy = 0.0
            }
            b.vx *= pow(0.64, dt)
        }

        let minX = edgePadding - 6.0
        let maxX = stageWidth - edgePadding + 6.0
        if b.x < minX {
            b.x = minX
            b.vx = abs(b.vx) * 0.86
        } else if b.x > maxX {
            b.x = maxX
            b.vx = -abs(b.vx) * 0.86
        }

        if b.age > 14.0 || (b.age > 4.2 && abs(b.vx) < 6.0 && b.y <= groundY + 3.2) {
            emitParticle(kind: .sparkle, x: b.x, y: b.y + 3.0, vx: 0, vy: 12, lifetime: 0.4, color: RGBAColor(hex: b.colorHex))
            ball = nil
        } else {
            ball = b
        }
    }

    private func updateParticles(dt: Double) {
        var i = 0
        while i < particles.count {
            particles[i].age += dt
            if particles[i].age >= particles[i].lifetime {
                particles.remove(at: i)
            } else {
                particles[i].x += particles[i].vx * dt
                particles[i].y += particles[i].vy * dt
                if particles[i].kind == .crumb {
                    particles[i].vy -= 92.0 * dt
                }
                i += 1
            }
        }
    }

    private func rebuildAmbientMotes() {
        ambientMotes.removeAll()
        switch theme {
        case .sakuraNight:
            let count = max(8, Int(stageWidth / 62.0))
            for _ in 0..<count {
                ambientMotes.append(AmbientMote(
                    x: randomDouble(in: 0...stageWidth),
                    y: randomDouble(in: 4.0...stageHeight),
                    vx: randomDouble(in: -12.0 ... -5.5),
                    vy: randomDouble(in: -4.8 ... -2.0),
                    size: randomDouble(in: 1.6...2.6),
                    phase: randomDouble(in: 0...(Double.pi * 2)),
                    alpha: randomDouble(in: 0.45...0.85)
                ))
            }
        case .tokyoRain:
            let count = max(14, Int(stageWidth / 34.0))
            for _ in 0..<count {
                ambientMotes.append(AmbientMote(
                    x: randomDouble(in: 0...stageWidth),
                    y: randomDouble(in: 2.0...stageHeight),
                    vx: -18.0,
                    vy: randomDouble(in: -85.0 ... -58.0),
                    size: randomDouble(in: 3.5...6.0),
                    phase: 0.0,
                    alpha: randomDouble(in: 0.16...0.38)
                ))
            }
        case .cozyRoom, .minimalOLED:
            break
        }
    }

    private func updateAmbientMotes(dt: Double) {
        guard !ambientMotes.isEmpty else { return }
        for i in ambientMotes.indices {
            ambientMotes[i].phase += dt * 2.2
            let sway = (theme == .sakuraNight) ? sin(ambientMotes[i].phase) * 3.5 : 0.0
            ambientMotes[i].x += (ambientMotes[i].vx + sway) * dt
            ambientMotes[i].y += ambientMotes[i].vy * dt

            if ambientMotes[i].y < 1.5 || ambientMotes[i].x < -8.0 {
                ambientMotes[i].x = randomDouble(in: 0...(stageWidth + 24.0))
                ambientMotes[i].y = stageHeight + randomDouble(in: 1.0...6.0)
            }
        }
    }

    private func updateBlinkingAndEars(dt: Double) {
        blinkTimer -= dt
        if blinkTimer <= 0 {
            if isBlinking {
                isBlinking = false
                blinkTimer = randomDouble(in: 2.4...5.4)
            } else {
                isBlinking = true
                blinkTimer = 0.14
            }
        }

        earTwitchTimer -= dt
        if earTwitchTimer <= 0 {
            earTwitchAmount = 1.0
            earTwitchTimer = randomDouble(in: 3.2...7.5)
        } else {
            earTwitchAmount = max(0.0, earTwitchAmount - dt * 5.2)
        }
    }

    // MARK: - Behavior State Machine

    private func updateBehavior(dt: Double) {
        // Priority interrupts (don't interrupt angry huff unless snack/ball/pet explicitly changed state)
        if state != .angry && state != .eatingSnack && state != .petted && state != .jumping {
            if pointerActive, pointerX != nil, state != .chasingPointer {
                enterState(.chasingPointer, duration: 12.0)
            } else if !snacks.isEmpty, state != .chasingSnack, state != .chasingPointer {
                enterState(.chasingSnack, duration: 14.0)
            } else if ball != nil, state != .chasingBall, state != .chasingSnack, state != .chasingPointer {
                enterState(.chasingBall, duration: 15.0)
            }
        }

        let walkSpeed = baseWalkSpeed * speedPreset.multiplier
        let runSpeed = baseRunSpeed * speedPreset.multiplier

        switch state {
        case .walking:
            x += Double(facing.rawValue) * walkSpeed * dt
            let minX = edgePadding
            let maxX = stageWidth - edgePadding
            if x <= minX {
                x = minX
                facing = .right
                enterState(.idle, duration: randomDouble(in: 0.9...2.1))
            } else if x >= maxX {
                x = maxX
                facing = .left
                enterState(.idle, duration: randomDouble(in: 0.9...2.1))
            } else if stateTimer >= stateDuration {
                chooseNextAutonomousAction()
            }

        case .idle:
            if autoSleepEnabled && idleSinceInteraction >= 52.0 {
                if sofaZone != nil {
                    sendToSofa(activity: .sleep)
                } else {
                    enterState(.sleeping, duration: 9999.0)
                }
            } else if stateTimer >= stateDuration {
                chooseNextAutonomousAction()
            }

        case .sitting:
            if autoSleepEnabled && idleSinceInteraction >= 52.0 {
                if sofaZone != nil {
                    sendToSofa(activity: .sleep)
                } else {
                    enterState(.sleeping, duration: 9999.0)
                }
            } else if stateTimer >= stateDuration {
                enterState(.walking, duration: randomDouble(in: 3.5...7.5))
            }

        case .walkingToSofa(let activity):
            guard let sofa = sofaZone else {
                enterState(.idle, duration: 1.2)
                return
            }
            let dx = sofa.centerX - x
            if abs(dx) <= 6.0 {
                x = sofa.centerX
                jumpVelocity = 34.0
                enterSofaActivity(activity, sofa: sofa)
            } else {
                facing = dx >= 0 ? .right : .left
                x = clampX(x + Double(facing.rawValue) * walkSpeed * 1.15 * dt)
            }

        case .loungingOnSofa:
            if let sofa = sofaZone { x = sofa.centerX }
            emotionParticleTimer += dt
            if emotionParticleTimer >= 2.8 {
                emotionParticleTimer = 0.0
                emitParticle(
                    kind: .musicNote,
                    x: x + Double(facing.rawValue) * 9.0,
                    y: 20.0,
                    vx: Double(facing.rawValue) * 4.0,
                    vy: 8.5,
                    lifetime: 1.3,
                    color: RGBAColor(hex: 0xF7B2C4)
                )
            }
            if autoSleepEnabled && idleSinceInteraction >= 52.0 {
                enterState(.sleepingOnSofa, duration: 9999.0)
            } else if stateTimer >= stateDuration {
                if randomDouble(in: 0...1) < 0.42 {
                    enterState(.gamingOnSofa, duration: randomDouble(in: 5.5...10.0))
                } else {
                    jumpVelocity = 30.0
                    facing = .right
                    enterState(.walking, duration: randomDouble(in: 4.0...8.0))
                }
            }

        case .gamingOnSofa:
            if let sofa = sofaZone { x = sofa.centerX }
            emotionParticleTimer += dt
            if emotionParticleTimer >= 2.2 {
                emotionParticleTimer = 0.0
                emitParticle(
                    kind: .sparkle,
                    x: x + Double(facing.rawValue) * 7.0,
                    y: 19.0,
                    vx: randomDouble(in: -5...5),
                    vy: 9.0,
                    lifetime: 0.9,
                    color: RGBAColor(hex: 0x8BE9FD)
                )
            }
            if autoSleepEnabled && idleSinceInteraction >= 58.0 {
                enterState(.sleepingOnSofa, duration: 9999.0)
            } else if stateTimer >= stateDuration {
                if randomDouble(in: 0...1) < 0.4 {
                    enterState(.loungingOnSofa, duration: randomDouble(in: 5.0...9.0))
                } else {
                    jumpVelocity = 30.0
                    facing = .right
                    enterState(.walking, duration: randomDouble(in: 4.0...8.0))
                }
            }

        case .sleeping, .sleepingOnSofa:
            if state == .sleepingOnSofa, let sofa = sofaZone { x = sofa.centerX }
            sleepParticleTimer += dt
            if sleepParticleTimer >= 1.4 {
                sleepParticleTimer = 0.0
                emitParticle(
                    kind: .sleepZ,
                    x: x + Double(facing.rawValue) * 8.0,
                    y: isOnSofa ? 18.0 : 14.0,
                    vx: Double(facing.rawValue) * 4.5,
                    vy: 8.5,
                    lifetime: 1.55,
                    color: RGBAColor(hex: 0xB8C7FF)
                )
            }

        case .chasingPointer:
            guard let px = pointerX, pointerActive else {
                enterState(.idle, duration: 1.0)
                return
            }
            let dx = px - x
            if abs(dx) > 13.0 {
                facing = dx >= 0 ? .right : .left
                let speed = min(runSpeed, max(walkSpeed, abs(dx) * 2.2))
                x = clampX(x + Double(facing.rawValue) * speed * dt)
                maybeEmitRunDust(dt: dt)
            } else {
                emotionParticleTimer += dt
                if emotionParticleTimer >= 0.45 {
                    emotionParticleTimer = 0.0
                    emitParticle(
                        kind: .heart,
                        x: x + randomDouble(in: -6...6),
                        y: 22.0,
                        vx: randomDouble(in: -6...6),
                        vy: 11.0,
                        lifetime: 0.85,
                        color: RGBAColor(hex: 0xFF8FB1)
                    )
                }
            }

        case .chasingSnack:
            guard let idx = nearestSnackIndex() else {
                enterState(.idle, duration: 1.2)
                return
            }
            let snack = snacks[idx]
            let dx = snack.x - x
            if abs(dx) <= 11.0 && snack.y <= groundY + 4.5 {
                let eatenKind = snacks.remove(at: idx).kind
                activeEatingSnack = eatenKind
                stats.snacksEaten += 1
                stats.happiness = min(1.0, stats.happiness + 0.14)
                emitBurst(kind: .heart, count: 2, color: RGBAColor(hex: 0xFF8FB1))
                emitBurst(kind: .crumb, count: 4, color: RGBAColor(hex: 0xFFE382))
                onSoundCue?(.snackNom)
                enterState(.eatingSnack, duration: 1.35)
            } else {
                facing = dx >= 0 ? .right : .left
                x = clampX(x + Double(facing.rawValue) * runSpeed * dt)
                maybeEmitRunDust(dt: dt)
            }

        case .eatingSnack:
            emotionParticleTimer += dt
            if emotionParticleTimer >= 0.34 {
                emotionParticleTimer = 0.0
                emitParticle(
                    kind: .crumb,
                    x: x + Double(facing.rawValue) * 5.0,
                    y: 12.0,
                    vx: randomDouble(in: -14...14),
                    vy: randomDouble(in: 12...24),
                    lifetime: 0.45,
                    color: RGBAColor(hex: 0xFFE382)
                )
            }
            if stateTimer >= stateDuration {
                activeEatingSnack = nil
                if !snacks.isEmpty {
                    enterState(.chasingSnack, duration: 12.0)
                } else {
                    enterState(.petted, duration: 0.85)
                }
            }

        case .chasingBall:
            guard var b = ball else {
                enterState(.idle, duration: 1.2)
                return
            }
            let dx = b.x - x
            if abs(dx) <= 13.0 && b.y <= 15.0 {
                let kickDir: Double = (x < stageWidth * 0.5) ? 1.0 : -1.0
                facing = kickDir > 0 ? .right : .left
                b.vx = kickDir * randomDouble(in: 138.0...190.0)
                b.vy = randomDouble(in: 50.0...76.0)
                b.age = min(b.age, 8.0)
                ball = b
                stats.happiness = min(1.0, stats.happiness + 0.05)
                if jumpY <= 0.1 {
                    jumpVelocity = 42.0
                }
                emitBurst(kind: .sparkle, count: 4, color: RGBAColor(hex: b.colorHex))
                onSoundCue?(.softBoop)
            } else {
                facing = dx >= 0 ? .right : .left
                x = clampX(x + Double(facing.rawValue) * runSpeed * dt)
                maybeEmitRunDust(dt: dt)
            }

        case .petted:
            emotionParticleTimer += dt
            if emotionParticleTimer >= 0.42 {
                emotionParticleTimer = 0.0
                emitParticle(
                    kind: .heart,
                    x: x + randomDouble(in: -7...7),
                    y: isOnSofa ? 22.0 : 21.0,
                    vx: randomDouble(in: -6...6),
                    vy: 12.0,
                    lifetime: 0.9,
                    color: RGBAColor(hex: 0xFF8FB1)
                )
            }
            if stateTimer >= stateDuration {
                enterState(.walking, duration: randomDouble(in: 3.8...7.0))
            }

        case .angry:
            emotionParticleTimer += dt
            if emotionParticleTimer >= 0.65 {
                emotionParticleTimer = 0.0
                emitAngerMark()
            }
            if stateTimer >= stateDuration {
                // Turns away and sulks cutely!
                facing = (facing == .right) ? .left : .right
                enterState(.sulking, duration: 3.8)
            }

        case .sulking:
            emotionParticleTimer += dt
            if emotionParticleTimer >= 1.1 {
                emotionParticleTimer = 0.0
                emitParticle(
                    kind: .gloomDots,
                    x: x + Double(facing.rawValue) * 6.0,
                    y: 22.0,
                    vx: 0,
                    vy: 6.0,
                    lifetime: 1.0,
                    color: RGBAColor(hex: 0x9BA6C4)
                )
            }
            if stateTimer >= stateDuration {
                enterState(.walking, duration: randomDouble(in: 3.5...7.0))
            }

        case .jumping, .surprised:
            if stateTimer >= stateDuration && jumpY <= 0.1 {
                enterState(.walking, duration: randomDouble(in: 3.5...7.0))
            }
        }
    }

    private func chooseNextAutonomousAction() {
        let roll = randomDouble(in: 0...1)
        if sofaZone != nil && roll < 0.30 {
            let act: SofaActivity = randomDouble(in: 0...1) < 0.55 ? .lounge : .game
            sendToSofa(activity: act)
        } else if roll < 0.48 {
            enterState(.idle, duration: randomDouble(in: 1.4...3.0))
        } else if roll < 0.62 {
            enterState(.sitting, duration: randomDouble(in: 2.8...5.2))
        } else {
            if randomDouble(in: 0...1) < 0.42 {
                facing = (facing == .right) ? .left : .right
            }
            enterState(.walking, duration: randomDouble(in: 3.8...8.0))
        }
    }

    private func enterSofaActivity(_ activity: SofaActivity, sofa: SofaZone) {
        x = sofa.centerX
        facing = .right
        switch activity {
        case .lounge:
            enterState(.loungingOnSofa, duration: randomDouble(in: 6.5...11.5))
        case .game:
            enterState(.gamingOnSofa, duration: randomDouble(in: 6.0...10.5))
        case .sleep:
            enterState(.sleepingOnSofa, duration: 9999.0)
            sleepParticleTimer = 0.35
        }
    }

    private func enterState(_ newState: ShiroState, duration: Double) {
        state = newState
        stateTimer = 0.0
        stateDuration = duration
        emotionParticleTimer = 0.0
    }

    private func nearestSnackIndex() -> Int? {
        guard !snacks.isEmpty else { return nil }
        var best = 0
        var bestDist = abs(snacks[0].x - x)
        for i in 1..<snacks.count {
            let d = abs(snacks[i].x - x)
            if d < bestDist {
                bestDist = d
                best = i
            }
        }
        return best
    }

    private func maybeEmitRunDust(dt: Double) {
        dustTimer += dt
        if dustTimer >= 0.16 && jumpY <= 0.5 {
            dustTimer = 0.0
            emitParticle(
                kind: .dust,
                x: x - Double(facing.rawValue) * 8.0,
                y: groundY + 1.5,
                vx: -Double(facing.rawValue) * 14.0,
                vy: 5.5,
                lifetime: 0.35,
                color: RGBAColor(hex: 0xD8E0F0, alpha: 0.55)
            )
        }
    }

    private func emitAngerMark() {
        emitParticle(
            kind: .angerMark,
            x: x + Double(facing.rawValue) * 7.5,
            y: 23.0 + jumpY,
            vx: Double(facing.rawValue) * 2.5,
            vy: 6.0,
            lifetime: 0.85,
            color: RGBAColor(hex: 0xFF5470)
        )
    }

    private func emitParticle(
        kind: ParticleKind,
        x: Double,
        y: Double,
        vx: Double,
        vy: Double,
        lifetime: Double,
        scale: Double = 1.0,
        color: RGBAColor
    ) {
        if particles.count >= 45 {
            particles.removeFirst()
        }
        particles.append(
            ShiroParticle(x: x, y: y, vx: vx, vy: vy, lifetime: lifetime, scale: scale, kind: kind, color: color)
        )
    }

    private func emitBurst(kind: ParticleKind, count: Int, color: RGBAColor) {
        for _ in 0..<count {
            emitParticle(
                kind: kind,
                x: x + randomDouble(in: -8.0...8.0),
                y: (isOnSofa ? 18.0 : 16.0) + jumpY + randomDouble(in: 0.0...5.0),
                vx: randomDouble(in: -20.0...20.0),
                vy: randomDouble(in: 10.0...24.0),
                lifetime: randomDouble(in: 0.55...0.95),
                color: color
            )
        }
    }

    private func clampX(_ value: Double) -> Double {
        let minX = edgePadding
        let maxX = max(minX, stageWidth - edgePadding)
        return min(max(value, minX), maxX)
    }

    // MARK: - Lightweight LCG RNG

    private func nextRandomUInt64() -> UInt64 {
        rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
        return rngState
    }

    private func randomDouble(in range: ClosedRange<Double>) -> Double {
        let unit = Double(nextRandomUInt64() >> 11) / Double(1 << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}
