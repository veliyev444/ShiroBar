import AppKit
import CoreGraphics
import Foundation
import ShiroCore

enum ShiroArtRenderer {
    // Shared faithful Shiro palette (matching uploaded reference art)
    private static let inkColor = CGColor(red: 0.11, green: 0.12, blue: 0.16, alpha: 1.0)
    private static let hairWhite = CGColor(red: 0.97, green: 0.98, blue: 1.0, alpha: 1.0)
    private static let hairShade = CGColor(red: 0.84, green: 0.88, blue: 0.94, alpha: 1.0)
    private static let skinPeach = CGColor(red: 1.0, green: 0.94, blue: 0.91, alpha: 1.0)
    private static let earPink = CGColor(red: 0.97, green: 0.70, blue: 0.78, alpha: 1.0)
    private static let cheekBlush = CGColor(red: 1.0, green: 0.56, blue: 0.69, alpha: 0.52)
    private static let irisDark = CGColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1.0)
    private static let irisLight = CGColor(red: 0.42, green: 0.45, blue: 0.54, alpha: 0.78)

    static func draw(simulation: ShiroSimulation, in ctx: CGContext, bounds: CGRect) {
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0 else { return }

        ctx.saveGState()
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high

        // 1. Background & Japanese/Anime Theme Scenery
        drawThemeBackground(simulation: simulation, width: width, height: height, in: ctx)

        // 2. Sofa / Bench Prop (behind Shiro when she stands in front or sits on it)
        if let sofa = simulation.sofaZone {
            drawLoungeProp(sofa: sofa, theme: simulation.theme, in: ctx)
        }

        // 3. Soft Shadow Beneath Shiro (when on floor)
        if !simulation.isOnSofa {
            drawFloorShadow(
                cx: CGFloat(simulation.x),
                groundY: CGFloat(simulation.groundY),
                jumpY: CGFloat(simulation.jumpY),
                isLying: simulation.isLyingDown,
                in: ctx
            )
        }

        // 4. Japanese Snacks
        for snack in simulation.snacks {
            drawSnack(snack, elapsed: simulation.elapsedTime, in: ctx)
        }

        // 5. Yarn Ball
        if let ball = simulation.ball {
            drawYarnBall(ball, in: ctx)
        }

        // 6. Active Finger Pointer Glow
        if simulation.pointerActive, let px = simulation.pointerX {
            drawPointerFirefly(x: CGFloat(px), elapsed: simulation.elapsedTime, in: ctx)
        }

        // 7. Shiro (Hero Chibi Anime Catgirl!)
        drawShiro(simulation: simulation, in: ctx)

        // 8. Foreground Ambient Motes (drifting sakura petals / soft rain)
        drawAmbientMotes(simulation: simulation, in: ctx)

        // 9. Expressive Anime Particles (♥, 💢, ♪, z Z, !, ✦, ...)
        for particle in simulation.particles {
            drawParticle(particle, in: ctx)
        }

        ctx.restoreGState()
    }

    // MARK: - Theme Backgrounds

    private static func drawThemeBackground(
        simulation: ShiroSimulation,
        width: CGFloat,
        height: CGFloat,
        in ctx: CGContext
    ) {
        // Pure OLED black canvas base
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let elapsed = simulation.elapsedTime

        switch simulation.theme {
        case .minimalOLED:
            // Ultra-minimal whisper hairline at bottom edge
            ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.24, alpha: 0.35))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 0.8))

        case .cozyRoom:
            // Subtle warm midnight-plum bedroom wall glow near lamp & window
            let lampX = min(width - 34.0, max(width * 0.84, 240.0))
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            // Soft warm paper floor lamp (andon) glow on right
            let lampGlow = [
                CGColor(red: 1.0, green: 0.78, blue: 0.48, alpha: 0.20),
                CGColor(red: 0.75, green: 0.48, blue: 0.36, alpha: 0.06),
                CGColor(red: 0, green: 0, blue: 0, alpha: 0)
            ] as CFArray
            if let grad = CGGradient(colorsSpace: colorSpace, colors: lampGlow, locations: [0, 0.5, 1]) {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: lampX, y: 15),
                    startRadius: 2,
                    endCenter: CGPoint(x: lampX, y: 15),
                    endRadius: 56,
                    options: []
                )
            }

            // Moonlit cozy bedroom window in the center-right background
            let winX = (width * 0.56).rounded()
            let winRect = CGRect(x: winX, y: 8.5, width: 36, height: 18.5)
            ctx.setFillColor(CGColor(red: 0.08, green: 0.10, blue: 0.19, alpha: 1.0))
            ctx.fill(winRect)
            // Tiny crescent moon inside window
            ctx.setFillColor(CGColor(red: 1.0, green: 0.94, blue: 0.74, alpha: 0.85))
            ctx.fillEllipse(in: CGRect(x: winX + 24, y: 20.5, width: 4.5, height: 4.5))
            ctx.setFillColor(CGColor(red: 0.08, green: 0.10, blue: 0.19, alpha: 1.0))
            ctx.fillEllipse(in: CGRect(x: winX + 25.6, y: 21.3, width: 4.0, height: 4.0))
            // Tiny stars in window
            ctx.setFillColor(CGColor(red: 0.88, green: 0.93, blue: 1.0, alpha: 0.65))
            ctx.fillEllipse(in: CGRect(x: winX + 8, y: 22, width: 1.3, height: 1.3))
            ctx.fillEllipse(in: CGRect(x: winX + 15, y: 18.5, width: 1.1, height: 1.1))
            // Window mullions & soft lavender curtains
            ctx.setStrokeColor(CGColor(red: 0.24, green: 0.21, blue: 0.30, alpha: 1.0))
            ctx.setLineWidth(1.2)
            ctx.stroke(winRect)
            ctx.move(to: CGPoint(x: winX + 18, y: 8.5))
            ctx.addLine(to: CGPoint(x: winX + 18, y: 27.0))
            ctx.move(to: CGPoint(x: winX, y: 17.5))
            ctx.addLine(to: CGPoint(x: winX + 36, y: 17.5))
            ctx.strokePath()
            // Soft drapes on sides of window
            ctx.setFillColor(CGColor(red: 0.22, green: 0.18, blue: 0.29, alpha: 0.85))
            ctx.fill(CGRect(x: winX - 3, y: 8.0, width: 5, height: 19.5))
            ctx.fill(CGRect(x: winX + 34, y: 8.0, width: 5, height: 19.5))

            // Cute tiny wall shelf with potted plant near far left
            if width > 320 {
                let shelfX: CGFloat = 24
                ctx.setFillColor(CGColor(red: 0.28, green: 0.21, blue: 0.22, alpha: 1.0))
                ctx.fill(CGRect(x: shelfX, y: 16.5, width: 22, height: 1.6))
                // Mini terracotta pot + leaves
                ctx.setFillColor(CGColor(red: 0.72, green: 0.42, blue: 0.34, alpha: 1.0))
                ctx.fill(CGRect(x: shelfX + 4, y: 18.1, width: 5, height: 3.4))
                ctx.setFillColor(CGColor(red: 0.36, green: 0.72, blue: 0.48, alpha: 0.9))
                ctx.fillEllipse(in: CGRect(x: shelfX + 3.2, y: 20.8, width: 3.4, height: 3.0))
                ctx.fillEllipse(in: CGRect(x: shelfX + 6.0, y: 21.0, width: 3.4, height: 2.8))
                // Mini pastel books
                ctx.setFillColor(CGColor(red: 0.90, green: 0.56, blue: 0.68, alpha: 0.85))
                ctx.fill(CGRect(x: shelfX + 13, y: 18.1, width: 2.4, height: 5.0))
                ctx.setFillColor(CGColor(red: 0.58, green: 0.72, blue: 0.92, alpha: 0.85))
                ctx.fill(CGRect(x: shelfX + 15.8, y: 18.1, width: 2.4, height: 4.2))
            }

            // Japanese Paper Floor Lamp (Andon) on right
            let lampPulse = CGFloat(0.90 + 0.10 * sin(elapsed * 2.1))
            ctx.setFillColor(CGColor(red: 0.24, green: 0.18, blue: 0.16, alpha: 1.0))
            ctx.fill(CGRect(x: lampX - 4.5, y: 2.0, width: 9, height: 1.6))
            ctx.setFillColor(CGColor(red: 1.0, green: 0.87, blue: 0.65, alpha: 0.88 * lampPulse))
            let shade = CGPath(roundedRect: CGRect(x: lampX - 4.0, y: 3.6, width: 8.0, height: 13.0), cornerWidth: 1.8, cornerHeight: 1.8, transform: nil)
            ctx.addPath(shade)
            ctx.fillPath()
            ctx.setStrokeColor(CGColor(red: 0.30, green: 0.22, blue: 0.18, alpha: 0.95))
            ctx.setLineWidth(1.0)
            ctx.addPath(shade)
            ctx.strokePath()
            ctx.move(to: CGPoint(x: lampX - 4, y: 10.0))
            ctx.addLine(to: CGPoint(x: lampX + 4, y: 10.0))
            ctx.strokePath()

            // Warm wooden tatami room baseboard + floor
            ctx.setFillColor(CGColor(red: 0.17, green: 0.13, blue: 0.14, alpha: 1.0))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 2.2))
            ctx.setFillColor(CGColor(red: 0.32, green: 0.24, blue: 0.24, alpha: 0.75))
            ctx.fill(CGRect(x: 0, y: 2.0, width: width, height: 0.6))

        case .sakuraNight:
            // Pale glowing full moon on right
            let moonX = width - 48.0
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let moonGlow = [
                CGColor(red: 1.0, green: 0.90, blue: 0.94, alpha: 0.24),
                CGColor(red: 0.98, green: 0.72, blue: 0.84, alpha: 0.06),
                CGColor(red: 0, green: 0, blue: 0, alpha: 0)
            ] as CFArray
            if let grad = CGGradient(colorsSpace: colorSpace, colors: moonGlow, locations: [0, 0.5, 1]) {
                ctx.drawRadialGradient(grad, startCenter: CGPoint(x: moonX, y: 20), startRadius: 3, endCenter: CGPoint(x: moonX, y: 20), endRadius: 34, options: [])
            }
            ctx.setFillColor(CGColor(red: 1.0, green: 0.96, blue: 0.88, alpha: 0.92))
            ctx.fillEllipse(in: CGRect(x: moonX - 6.0, y: 14.0, width: 12.0, height: 12.0))

            // Twinkling stars
            let spacing: CGFloat = 46.0
            let count = Int(width / spacing)
            for i in 0...count {
                let sx = CGFloat(i) * spacing + CGFloat((i * 17) % 24)
                let sy = 14.0 + CGFloat((i * 11) % 13)
                if abs(sx - moonX) < 18 { continue }
                let tw = CGFloat(0.28 + 0.55 * (0.5 + 0.5 * sin(elapsed * 1.6 + Double(i * 13))))
                ctx.setFillColor(CGColor(red: 1.0, green: 0.92, blue: 0.96, alpha: tw))
                ctx.fillEllipse(in: CGRect(x: sx, y: sy, width: 1.3, height: 1.3))
            }

            // Silhouetted Crimson Torii Gate in mid-right background
            let toriiX = (width * 0.64).rounded()
            let toriiColor = CGColor(red: 0.42, green: 0.10, blue: 0.16, alpha: 0.82)
            ctx.setFillColor(toriiColor)
            // Pillars
            ctx.fill(CGRect(x: toriiX - 11, y: 2.0, width: 2.6, height: 18.0))
            ctx.fill(CGRect(x: toriiX + 8.4, y: 2.0, width: 2.6, height: 18.0))
            // Lower beam (nuki)
            ctx.fill(CGRect(x: toriiX - 15, y: 15.2, width: 30, height: 1.8))
            // Top curved beam (kasagi)
            let kasagi = CGMutablePath()
            kasagi.move(to: CGPoint(x: toriiX - 18, y: 21.5))
            kasagi.addQuadCurve(to: CGPoint(x: toriiX + 18, y: 21.5), control: CGPoint(x: toriiX, y: 19.2))
            kasagi.addLine(to: CGPoint(x: toriiX + 16, y: 18.8))
            kasagi.addQuadCurve(to: CGPoint(x: toriiX - 16, y: 18.8), control: CGPoint(x: toriiX, y: 17.6))
            kasagi.closeSubpath()
            ctx.addPath(kasagi)
            ctx.fillPath()
            // Center tablet
            ctx.fill(CGRect(x: toriiX - 1.5, y: 16.5, width: 3.0, height: 3.2))

            // Subtle sakura branch overhang at top-right corner
            ctx.setStrokeColor(CGColor(red: 0.24, green: 0.16, blue: 0.20, alpha: 0.9))
            ctx.setLineWidth(1.6)
            ctx.move(to: CGPoint(x: width, y: 28))
            ctx.addQuadCurve(to: CGPoint(x: width - 38, y: 24), control: CGPoint(x: width - 18, y: 28))
            ctx.strokePath()
            let blossoms: [(CGFloat, CGFloat)] = [(-8, 26), (-16, 27), (-25, 25), (-34, 24), (-12, 24)]
            for (dx, by) in blossoms {
                ctx.setFillColor(CGColor(red: 1.0, green: 0.72, blue: 0.84, alpha: 0.72))
                ctx.fillEllipse(in: CGRect(x: width + dx, y: by, width: 3.6, height: 3.2))
            }

            // Wooden shrine path floor
            ctx.setFillColor(CGColor(red: 0.14, green: 0.10, blue: 0.14, alpha: 1.0))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 2.2))
            ctx.setFillColor(CGColor(red: 0.45, green: 0.24, blue: 0.34, alpha: 0.55))
            ctx.fill(CGRect(x: 0, y: 2.0, width: width, height: 0.6))

        case .tokyoRain:
            // Distant Lo-fi Tokyo anime skyline silhouettes with soft warm & cyan bokeh windows
            var bx: CGFloat = 10.0
            var idx = 0
            while bx < width {
                let bw = CGFloat(18 + ((idx * 13) % 20))
                let bh = CGFloat(10 + ((idx * 9) % 14))
                ctx.setFillColor(CGColor(red: 0.06, green: 0.07, blue: 0.13, alpha: 1.0))
                ctx.fill(CGRect(x: bx, y: 2.0, width: bw, height: bh))

                var wy: CGFloat = 5.5
                while wy < bh - 1.5 {
                    var wx = bx + 3.5
                    while wx + 2.0 < bx + bw - 2.5 {
                        let hash = (idx * 29 + Int(wx) * 7 + Int(wy) * 11) % 10
                        if hash < 3 {
                            let pulse = CGFloat(0.50 + 0.30 * sin(elapsed * 1.1 + Double(idx + Int(wx))))
                            if hash == 0 {
                                ctx.setFillColor(CGColor(red: 0.45, green: 0.88, blue: 1.0, alpha: pulse * 0.55))
                            } else if hash == 1 {
                                ctx.setFillColor(CGColor(red: 1.0, green: 0.76, blue: 0.46, alpha: pulse * 0.62))
                            } else {
                                ctx.setFillColor(CGColor(red: 1.0, green: 0.52, blue: 0.74, alpha: pulse * 0.52))
                            }
                            ctx.fill(CGRect(x: wx, y: wy, width: 2.0, height: 1.8))
                        }
                        wx += 5.0
                    }
                    wy += 4.2
                }
                bx += bw + CGFloat(5 + ((idx * 7) % 10))
                idx += 1
            }

            // Wet reflective pavement floor line
            ctx.setFillColor(CGColor(red: 0.08, green: 0.10, blue: 0.18, alpha: 1.0))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 2.2))
            ctx.setFillColor(CGColor(red: 0.45, green: 0.72, blue: 0.96, alpha: 0.48))
            ctx.fill(CGRect(x: 0, y: 1.9, width: width, height: 0.7))
        }
    }

    // MARK: - Interactive Sofa / Bench Prop

    private static func drawLoungeProp(sofa: SofaZone, theme: ShiroTheme, in ctx: CGContext) {
        let minX = CGFloat(sofa.minX)
        let width = CGFloat(sofa.width)

        switch theme {
        case .cozyRoom:
            // Cute plush mauve-charcoal anime sofa with pastel sakura pillow!
            let sofaBack = CGColor(red: 0.25, green: 0.20, blue: 0.30, alpha: 1.0)
            let sofaSeat = CGColor(red: 0.33, green: 0.27, blue: 0.39, alpha: 1.0)
            let sofaArm = CGColor(red: 0.28, green: 0.22, blue: 0.34, alpha: 1.0)
            let sofaRim = CGColor(red: 0.48, green: 0.40, blue: 0.56, alpha: 0.75)

            // Wooden legs
            ctx.setFillColor(CGColor(red: 0.30, green: 0.21, blue: 0.18, alpha: 1.0))
            ctx.fill(CGRect(x: minX + 4, y: 2.0, width: 2.4, height: 2.4))
            ctx.fill(CGRect(x: minX + width - 6.4, y: 2.0, width: 2.4, height: 2.4))

            // Backrest
            let backPath = CGPath(roundedRect: CGRect(x: minX + 3, y: 5.5, width: width - 6, height: 9.8), cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)
            ctx.setFillColor(sofaBack)
            ctx.addPath(backPath)
            ctx.fillPath()
            ctx.setStrokeColor(sofaRim)
            ctx.setLineWidth(0.8)
            ctx.addPath(backPath)
            ctx.strokePath()

            // Seat cushion
            let seatPath = CGPath(roundedRect: CGRect(x: minX + 3, y: 3.8, width: width - 6, height: 4.8), cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
            ctx.setFillColor(sofaSeat)
            ctx.addPath(seatPath)
            ctx.fillPath()

            // Cushion seam
            ctx.setStrokeColor(CGColor(red: 0.16, green: 0.12, blue: 0.20, alpha: 0.7))
            ctx.setLineWidth(0.8)
            ctx.move(to: CGPoint(x: minX + width * 0.5, y: 4.0))
            ctx.addLine(to: CGPoint(x: minX + width * 0.5, y: 14.5))
            ctx.strokePath()

            // Left & right rounded armrests
            let leftArm = CGPath(roundedRect: CGRect(x: minX, y: 3.8, width: 6.2, height: 8.6), cornerWidth: 2.8, cornerHeight: 2.8, transform: nil)
            let rightArm = CGPath(roundedRect: CGRect(x: minX + width - 6.2, y: 3.8, width: 6.2, height: 8.6), cornerWidth: 2.8, cornerHeight: 2.8, transform: nil)
            ctx.setFillColor(sofaArm)
            ctx.addPath(leftArm)
            ctx.addPath(rightArm)
            ctx.fillPath()
            ctx.setStrokeColor(sofaRim)
            ctx.setLineWidth(0.7)
            ctx.addPath(leftArm)
            ctx.addPath(rightArm)
            ctx.strokePath()

            // Soft pastel sakura throw pillow resting on left side of sofa
            ctx.saveGState()
            ctx.translateBy(x: minX + 11.5, y: 9.6)
            ctx.rotate(by: -0.18)
            let pillow = CGPath(roundedRect: CGRect(x: -5.5, y: -3.0, width: 11.0, height: 6.2), cornerWidth: 2.4, cornerHeight: 2.4, transform: nil)
            ctx.setFillColor(CGColor(red: 0.96, green: 0.72, blue: 0.81, alpha: 0.92))
            ctx.addPath(pillow)
            ctx.fillPath()
            ctx.setStrokeColor(CGColor(red: 0.65, green: 0.42, blue: 0.52, alpha: 0.7))
            ctx.setLineWidth(0.6)
            ctx.addPath(pillow)
            ctx.strokePath()
            ctx.restoreGState()

        case .sakuraNight:
            // Traditional Japanese wooden bench (engawa) with crimson-sakura zabuton cushion
            ctx.setFillColor(CGColor(red: 0.28, green: 0.18, blue: 0.15, alpha: 1.0))
            ctx.fill(CGRect(x: minX + 6, y: 2.0, width: 3.0, height: 3.8))
            ctx.fill(CGRect(x: minX + width - 9, y: 2.0, width: 3.0, height: 3.8))
            let bench = CGPath(roundedRect: CGRect(x: minX, y: 4.8, width: width, height: 2.6), cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            ctx.setFillColor(CGColor(red: 0.38, green: 0.24, blue: 0.19, alpha: 1.0))
            ctx.addPath(bench)
            ctx.fillPath()
            // Red traditional mat/cushion
            let mat = CGPath(roundedRect: CGRect(x: minX + 6, y: 6.6, width: width - 12, height: 2.2), cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            ctx.setFillColor(CGColor(red: 0.74, green: 0.22, blue: 0.32, alpha: 0.90))
            ctx.addPath(mat)
            ctx.fillPath()

        case .tokyoRain:
            // Cozy low lo-fi floor futon / window cushion
            let cushion = CGPath(roundedRect: CGRect(x: minX + 2, y: 2.2, width: width - 4, height: 5.0), cornerWidth: 2.6, cornerHeight: 2.6, transform: nil)
            ctx.setFillColor(CGColor(red: 0.18, green: 0.22, blue: 0.34, alpha: 0.96))
            ctx.addPath(cushion)
            ctx.fillPath()
            ctx.setStrokeColor(CGColor(red: 0.48, green: 0.62, blue: 0.88, alpha: 0.55))
            ctx.setLineWidth(0.8)
            ctx.addPath(cushion)
            ctx.strokePath()
            // Soft pillow on left
            let pillow = CGPath(roundedRect: CGRect(x: minX + 6, y: 6.0, width: 12, height: 4.2), cornerWidth: 2.0, cornerHeight: 2.0, transform: nil)
            ctx.setFillColor(CGColor(red: 0.86, green: 0.74, blue: 0.94, alpha: 0.88))
            ctx.addPath(pillow)
            ctx.fillPath()

        case .minimalOLED:
            break
        }
    }

    // MARK: - Hero Chibi Anime Character: SHIRO

    private static func drawShiro(simulation: ShiroSimulation, in ctx: CGContext) {
        let baseX = CGFloat(simulation.x + simulation.angerShakeX)
        let flipX: CGFloat = (simulation.facing == .left) ? -1.0 : 1.0

        if simulation.state == .loungingOnSofa || simulation.state == .sleepingOnSofa || simulation.state == .sleeping {
            let baseY: CGFloat
            if let sofa = simulation.sofaZone, simulation.isOnSofa {
                baseY = CGFloat(sofa.seatY) + 1.0 + CGFloat(simulation.jumpY)
            } else {
                baseY = CGFloat(simulation.groundY) + CGFloat(simulation.jumpY)
            }
            drawShiroLoungingOrSleeping(
                cx: baseX,
                baseY: baseY,
                flipX: flipX,
                isSleeping: (simulation.state == .sleeping || simulation.state == .sleepingOnSofa),
                isOnSofa: simulation.isOnSofa,
                simulation: simulation,
                in: ctx
            )
            return
        }

        // Standing / Walking / Sitting / Gaming / Angry / Sulking / Petted / Jumping
        let baseY: CGFloat
        if let sofa = simulation.sofaZone, simulation.isOnSofa {
            baseY = CGFloat(sofa.seatY) + 0.5 + CGFloat(simulation.jumpY)
        } else {
            baseY = CGFloat(simulation.groundY) + CGFloat(simulation.jumpY)
        }

        ctx.saveGState()
        ctx.translateBy(x: baseX, y: baseY)
        ctx.scaleBy(x: flipX, y: 1.0)

        let t = simulation.elapsedTime
        let walk = simulation.walkCyclePhase
        let isMoving = simulation.isMoving
        let isRunning = simulation.isRunning
        let isSitting = simulation.isSitting
        let isAngry = (simulation.state == .angry)
        let isGaming = (simulation.state == .gamingOnSofa)
        let isJumping = (simulation.state == .jumping || simulation.jumpY > 1.0)

        let bobY: CGFloat
        if isMoving {
            bobY = CGFloat(abs(sin(walk)) * (isRunning ? 1.4 : 0.85))
        } else if simulation.state == .petted {
            bobY = CGFloat(abs(sin(t * 7.0)) * 0.8)
        } else {
            bobY = CGFloat(sin(t * 2.2) * 0.25)
        }

        let leanAngle: CGFloat = isRunning ? -0.09 : (isMoving ? -0.03 : (isAngry ? -0.04 : 0.0))
        ctx.rotate(by: leanAngle)

        // 1. Expressive Animated White Cat Tail (behind body, curving left since character faces right!)
        drawCatTail(
            origin: CGPoint(x: -3.2, y: (isSitting ? 4.2 : 6.0) + bobY * 0.5),
            tailPhase: simulation.tailPhase,
            isAngry: isAngry,
            isHappy: (simulation.state == .petted || simulation.state == .eatingSnack),
            in: ctx
        )

        // 2. Cute Bare Chibi Legs
        drawChibiLegs(walk: walk, isMoving: isMoving, isRunning: isRunning, isSitting: isSitting, isJumping: isJumping, in: ctx)

        // 3. Oversized White T-Shirt & Long Sleeves
        let shirtBottomY: CGFloat = (isSitting ? 2.4 : 3.8) + bobY * 0.7
        drawOversizedWhiteShirt(
            bottomY: shirtBottomY,
            walk: walk,
            isMoving: isMoving,
            isJumping: isJumping,
            isGaming: isGaming,
            isAngry: isAngry,
            isEating: (simulation.state == .eatingSnack),
            in: ctx
        )

        // 4. Optional Handheld Console (when gaming on sofa!) or Held Snack (when eating!)
        if isGaming {
            drawMiniConsole(origin: CGPoint(x: 4.5, y: shirtBottomY + 2.8), elapsed: t, in: ctx)
        } else if simulation.state == .eatingSnack, let kind = simulation.activeEatingSnack {
            drawHeldSnack(kind: kind, origin: CGPoint(x: 5.5, y: shirtBottomY + 4.4 + CGFloat(sin(t * 14.0) * 0.6)), in: ctx)
        }

        // 5. Chibi Head (fluffy snow-white bob hair, pink cat ears, X-hairpin, signature eyes!)
        let headCenterY: CGFloat = (isSitting ? 13.8 : 15.6) + bobY
        drawShiroHead(
            center: CGPoint(x: 0.4, y: headCenterY),
            expression: simulation.expression,
            earTwitch: CGFloat(simulation.earTwitchAmount),
            hairSway: CGFloat(sin(isMoving ? walk : t * 1.9) * (isRunning ? 1.1 : 0.35)),
            isGaming: isGaming,
            in: ctx
        )

        ctx.restoreGState()
    }

    // MARK: - Lounging / Sleeping Pose on Sofa or Floor

    private static func drawShiroLoungingOrSleeping(
        cx: CGFloat,
        baseY: CGFloat,
        flipX: CGFloat,
        isSleeping: Bool,
        isOnSofa: Bool,
        simulation: ShiroSimulation,
        in ctx: CGContext
    ) {
        let t = simulation.elapsedTime
        let breath = CGFloat(sin(t * (isSleeping ? 1.8 : 2.8)) * 0.35)

        ctx.saveGState()
        ctx.translateBy(x: cx, y: baseY)
        ctx.scaleBy(x: flipX, y: 1.0)

        // Cozy swaying tail curving off the back right end
        let tailWave = CGFloat(sin(simulation.tailPhase) * (isSleeping ? 0.9 : 2.2))
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 10.5, y: 3.2))
        tail.addCurve(
            to: CGPoint(x: 18.0, y: 5.5 + tailWave),
            control1: CGPoint(x: 14.5, y: 1.8),
            control2: CGPoint(x: 16.5, y: 6.5 + tailWave)
        )
        ctx.setLineCap(.round)
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(3.6)
        ctx.addPath(tail)
        ctx.strokePath()
        ctx.setStrokeColor(hairWhite)
        ctx.setLineWidth(2.1)
        ctx.addPath(tail)
        ctx.strokePath()

        // Cute kicking bare chibi legs (lazily kicking when lounging, still when sleeping!)
        let kick1: CGFloat = isSleeping ? 0.0 : CGFloat(sin(t * 4.2) * 1.8)
        let kick2: CGFloat = isSleeping ? 0.0 : CGFloat(sin(t * 4.2 + 1.8) * 1.8)
        drawRoundedLimb(from: CGPoint(x: 8.0, y: 2.2), to: CGPoint(x: 13.5, y: 3.0 + max(0, kick1)), width: 2.6, fill: skinPeach, in: ctx)
        drawRoundedLimb(from: CGPoint(x: 7.5, y: 3.2), to: CGPoint(x: 13.0, y: 4.5 + max(0, kick2)), width: 2.5, fill: skinPeach, in: ctx)

        // Horizontal oversized white sleep-shirt body
        let bodyRect = CGRect(x: -4.0, y: 1.2, width: 14.5, height: 6.6 + breath)
        let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 3.2, cornerHeight: 3.2, transform: nil)
        ctx.setFillColor(hairWhite)
        ctx.addPath(bodyPath)
        ctx.fillPath()
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.95)
        ctx.addPath(bodyPath)
        ctx.strokePath()

        // Optional cozy pastel pink corner blanket when sleeping on sofa!
        if isSleeping && isOnSofa {
            let blanket = CGPath(roundedRect: CGRect(x: 1.5, y: 1.2, width: 10.5, height: 6.2 + breath), cornerWidth: 2.4, cornerHeight: 2.4, transform: nil)
            ctx.setFillColor(CGColor(red: 0.97, green: 0.75, blue: 0.85, alpha: 0.92))
            ctx.addPath(blanket)
            ctx.fillPath()
            ctx.setStrokeColor(CGColor(red: 0.65, green: 0.42, blue: 0.54, alpha: 0.85))
            ctx.setLineWidth(0.75)
            ctx.addPath(blanket)
            ctx.strokePath()
        }

        // Cute sleeve arm tucked under chin
        drawRoundedLimb(from: CGPoint(x: -2.0, y: 4.6), to: CGPoint(x: -6.2, y: 3.6), width: 2.8, fill: hairWhite, in: ctx)

        // Head resting cozily on left pillow / arm
        ctx.saveGState()
        ctx.translateBy(x: -8.2, y: 7.4 + breath * 0.6)
        ctx.rotate(by: isSleeping ? 0.22 : 0.10)
        drawShiroHead(
            center: .zero,
            expression: isSleeping ? .sleeping : simulation.expression,
            earTwitch: CGFloat(simulation.earTwitchAmount),
            hairSway: 0.0,
            isGaming: false,
            in: ctx
        )
        ctx.restoreGState()

        ctx.restoreGState()
    }

    // MARK: - Shiro Anatomy Sub-Renderers

    private static func drawCatTail(
        origin: CGPoint,
        tailPhase: Double,
        isAngry: Bool,
        isHappy: Bool,
        in ctx: CGContext
    ) {
        let sway = CGFloat(sin(tailPhase))
        let tipX: CGFloat
        let tipY: CGFloat
        let ctrl1: CGPoint
        let ctrl2: CGPoint

        if isAngry {
            // Spiky raised flicking angry cat tail!
            tipX = origin.x - 6.5 + sway * 2.5
            tipY = origin.y + 8.5
            ctrl1 = CGPoint(x: origin.x - 5.5, y: origin.y + 1.5)
            ctrl2 = CGPoint(x: origin.x - 8.5 - sway * 2.0, y: origin.y + 5.5)
        } else if isHappy {
            // Perky S-curve happy tail
            tipX = origin.x - 6.2 + sway * 1.4
            tipY = origin.y + 7.2
            ctrl1 = CGPoint(x: origin.x - 6.0, y: origin.y - 0.8)
            ctrl2 = CGPoint(x: origin.x - 9.2 + sway, y: origin.y + 4.5)
        } else {
            // Classic graceful S-curve tail matching uploaded reference drawing!
            tipX = origin.x - 7.5 + sway * 1.2
            tipY = origin.y + 5.8 + CGFloat(cos(tailPhase) * 0.7)
            ctrl1 = CGPoint(x: origin.x - 5.5, y: origin.y - 1.5)
            ctrl2 = CGPoint(x: origin.x - 9.0 + sway * 0.8, y: origin.y + 2.2)
        }

        let path = CGMutablePath()
        path.move(to: origin)
        path.addCurve(to: CGPoint(x: tipX, y: tipY), control1: ctrl1, control2: ctrl2)

        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(isAngry ? 3.9 : 3.4)
        ctx.addPath(path)
        ctx.strokePath()

        ctx.setStrokeColor(hairWhite)
        ctx.setLineWidth(isAngry ? 2.4 : 2.0)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawChibiLegs(
        walk: Double,
        isMoving: Bool,
        isRunning: Bool,
        isSitting: Bool,
        isJumping: Bool,
        in ctx: CGContext
    ) {
        if isSitting {
            // Cute seated little legs extended forward
            drawRoundedLimb(from: CGPoint(x: -1.6, y: 2.2), to: CGPoint(x: 2.2, y: 1.2), width: 2.4, fill: skinPeach, in: ctx)
            drawRoundedLimb(from: CGPoint(x: 1.0, y: 2.2), to: CGPoint(x: 4.8, y: 1.3), width: 2.4, fill: skinPeach, in: ctx)
            return
        }

        let stride: CGFloat = isMoving ? CGFloat(sin(walk) * (isRunning ? 2.8 : 1.7)) : 0.0
        let lift1: CGFloat = isJumping ? 1.0 : (isMoving ? max(0, CGFloat(cos(walk) * 1.1)) : 0.0)
        let lift2: CGFloat = isJumping ? 1.0 : (isMoving ? max(0, CGFloat(-cos(walk) * 1.1)) : 0.0)

        // Back leg
        drawRoundedLimb(
            from: CGPoint(x: -1.8, y: 4.8),
            to: CGPoint(x: -1.8 - stride, y: 1.1 + lift2),
            width: 2.4,
            fill: skinPeach,
            in: ctx
        )
        // Front leg
        drawRoundedLimb(
            from: CGPoint(x: 1.8, y: 4.8),
            to: CGPoint(x: 1.8 + stride, y: 1.1 + lift1),
            width: 2.4,
            fill: skinPeach,
            in: ctx
        )
    }

    private static func drawOversizedWhiteShirt(
        bottomY: CGFloat,
        walk: Double,
        isMoving: Bool,
        isJumping: Bool,
        isGaming: Bool,
        isAngry: Bool,
        isEating: Bool,
        in ctx: CGContext
    ) {
        let topY = bottomY + 7.2
        let swing = isMoving ? CGFloat(sin(walk) * 1.4) : 0.0

        // Back arm sleeve (oversized white sleeve)
        let backArmEnd: CGPoint
        if isJumping {
            backArmEnd = CGPoint(x: -5.2, y: topY + 1.8)
        } else if isGaming {
            backArmEnd = CGPoint(x: 3.4, y: bottomY + 3.2)
        } else {
            backArmEnd = CGPoint(x: -4.2 - swing * 0.7, y: bottomY + 1.4)
        }
        drawRoundedLimb(from: CGPoint(x: -2.5, y: topY - 1.2), to: backArmEnd, width: 2.8, fill: hairShade, in: ctx)

        // Main oversized baggy white A-line t-shirt trapezoid (matches uploaded drawing!)
        let shirt = CGMutablePath()
        shirt.move(to: CGPoint(x: -3.2, y: topY))
        shirt.addLine(to: CGPoint(x: 3.2, y: topY))
        shirt.addQuadCurve(to: CGPoint(x: 4.8, y: bottomY), control: CGPoint(x: 4.4, y: bottomY + 3.2))
        shirt.addLine(to: CGPoint(x: -4.8, y: bottomY))
        shirt.addQuadCurve(to: CGPoint(x: -3.2, y: topY), control: CGPoint(x: -4.4, y: bottomY + 3.2))
        shirt.closeSubpath()

        ctx.setFillColor(hairWhite)
        ctx.addPath(shirt)
        ctx.fillPath()

        // Subtle cool-gray fold shadow at hem
        ctx.setFillColor(CGColor(red: 0.86, green: 0.89, blue: 0.95, alpha: 0.65))
        ctx.fill(CGRect(x: -4.2, y: bottomY + 0.3, width: 8.4, height: 1.2))

        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.95)
        ctx.setLineJoin(.round)
        ctx.addPath(shirt)
        ctx.strokePath()

        // Little collar curve
        ctx.setStrokeColor(hairShade)
        ctx.setLineWidth(0.8)
        ctx.move(to: CGPoint(x: -1.8, y: topY - 0.3))
        ctx.addQuadCurve(to: CGPoint(x: 1.8, y: topY - 0.3), control: CGPoint(x: 0, y: topY - 1.8))
        ctx.strokePath()

        // Front arm sleeve + tiny peach hand peeking out
        let frontArmEnd: CGPoint
        if isJumping {
            frontArmEnd = CGPoint(x: 5.2, y: topY + 1.8)
        } else if isGaming {
            frontArmEnd = CGPoint(x: 4.4, y: bottomY + 3.0)
        } else if isEating {
            frontArmEnd = CGPoint(x: 4.6, y: bottomY + 4.4)
        } else if isAngry {
            frontArmEnd = CGPoint(x: 4.4, y: bottomY + 2.6)
        } else {
            frontArmEnd = CGPoint(x: 4.2 + swing * 0.7, y: bottomY + 1.4)
        }
        // Tiny hand peeking out of sleeve
        ctx.setFillColor(skinPeach)
        ctx.fillEllipse(in: CGRect(x: frontArmEnd.x - 1.0, y: frontArmEnd.y - 1.0, width: 2.0, height: 2.0))
        drawRoundedLimb(from: CGPoint(x: 2.6, y: topY - 1.2), to: frontArmEnd, width: 2.8, fill: hairWhite, in: ctx)
    }

    private static func drawShiroHead(
        center: CGPoint,
        expression: ShiroExpression,
        earTwitch: CGFloat,
        hairSway: CGFloat,
        isGaming: Bool,
        in ctx: CGContext
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // 1. Back Fluffy Bob Hair
        let backHair = CGMutablePath()
        backHair.move(to: CGPoint(x: -6.4 - hairSway * 0.4, y: -4.2))
        backHair.addCurve(to: CGPoint(x: 0.0, y: 6.2), control1: CGPoint(x: -7.6, y: 2.6), control2: CGPoint(x: -4.4, y: 6.2))
        backHair.addCurve(to: CGPoint(x: 6.2 + hairSway * 0.2, y: -4.2), control1: CGPoint(x: 4.4, y: 6.2), control2: CGPoint(x: 7.4, y: 2.6))
        backHair.addLine(to: CGPoint(x: -6.4 - hairSway * 0.4, y: -4.2))
        backHair.closeSubpath()

        ctx.setFillColor(hairShade)
        ctx.addPath(backHair)
        ctx.fillPath()
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.95)
        ctx.setLineJoin(.round)
        ctx.addPath(backHair)
        ctx.strokePath()

        // 2. Fluffy White Cat Ears with Soft Pink Inner Triangles (+ live twitch!)
        let twitchAngle = earTwitch * 0.22
        drawChibiEar(
            in: ctx,
            anchor: CGPoint(x: -4.0, y: 4.5),
            tip: CGPoint(x: -6.4, y: 9.2),
            innerBase: CGPoint(x: -1.2, y: 5.8),
            angle: twitchAngle
        )
        drawChibiEar(
            in: ctx,
            anchor: CGPoint(x: 4.0, y: 4.5),
            tip: CGPoint(x: 6.4, y: 9.2),
            innerBase: CGPoint(x: 1.2, y: 5.8),
            angle: -twitchAngle * 0.5
        )

        // 3. Round Chibi Face
        let faceRect = CGRect(x: -5.3, y: -4.6, width: 10.6, height: 9.2)
        ctx.setFillColor(skinPeach)
        ctx.fillEllipse(in: faceRect)
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.85)
        ctx.strokeEllipse(in: faceRect)

        // Subtle console screen cyan reflection on face when gaming!
        if isGaming {
            ctx.setFillColor(CGColor(red: 0.55, green: 0.92, blue: 1.0, alpha: 0.16))
            ctx.fillEllipse(in: CGRect(x: -2.0, y: -3.8, width: 6.5, height: 5.5))
        }

        // 4. Cheek Blush (stronger when happy or angry/pouting!)
        let blushAlpha: CGFloat = (expression == .happy || expression == .eating || expression == .angry) ? 0.68 : 0.40
        ctx.setFillColor(CGColor(red: 1.0, green: 0.56, blue: 0.69, alpha: blushAlpha))
        ctx.fillEllipse(in: CGRect(x: -4.3, y: -2.7, width: 2.3, height: 1.3))
        ctx.fillEllipse(in: CGRect(x: 2.4, y: -2.7, width: 2.3, height: 1.3))

        // 5. Eyes & Mouth according to Expression
        drawExpressionFace(expression, in: ctx)

        // 6. Front Fluffy Snow-White Crown, Soft Curved Anime Bangs & Side Locks
        let frontHair = CGMutablePath()
        frontHair.move(to: CGPoint(x: -6.4, y: 0.4))
        frontHair.addCurve(to: CGPoint(x: 0.0, y: 6.4), control1: CGPoint(x: -6.8, y: 4.3), control2: CGPoint(x: -3.8, y: 6.4))
        frontHair.addCurve(to: CGPoint(x: 6.4, y: 0.4), control1: CGPoint(x: 3.8, y: 6.4), control2: CGPoint(x: 6.8, y: 4.3))
        // Right side lock
        frontHair.addCurve(to: CGPoint(x: 5.5 + hairSway * 0.25, y: -4.7), control1: CGPoint(x: 6.8, y: -2.0), control2: CGPoint(x: 6.4, y: -3.6))
        frontHair.addLine(to: CGPoint(x: 4.3, y: -1.1))
        // Soft curved anime bangs hanging cleanly to upper lash line
        frontHair.addQuadCurve(to: CGPoint(x: 3.3, y: 0.8), control: CGPoint(x: 3.8, y: -0.3))
        frontHair.addQuadCurve(to: CGPoint(x: 2.3, y: -0.7), control: CGPoint(x: 2.8, y: 0.1))
        frontHair.addLine(to: CGPoint(x: 0.9, y: -0.7))
        frontHair.addQuadCurve(to: CGPoint(x: 0.2, y: 1.0), control: CGPoint(x: 0.5, y: 0.2))
        frontHair.addQuadCurve(to: CGPoint(x: -0.6, y: -0.7), control: CGPoint(x: -0.2, y: 0.2))
        frontHair.addLine(to: CGPoint(x: -2.1, y: -0.7))
        frontHair.addQuadCurve(to: CGPoint(x: -2.9, y: 0.9), control: CGPoint(x: -2.5, y: 0.1))
        frontHair.addQuadCurve(to: CGPoint(x: -3.9, y: -0.8), control: CGPoint(x: -3.5, y: -0.2))
        // Left side lock (holds X-clip cleanly inside!)
        frontHair.addLine(to: CGPoint(x: -4.4, y: -2.2))
        frontHair.addCurve(to: CGPoint(x: -5.6 - hairSway * 0.35, y: -4.9), control1: CGPoint(x: -4.7, y: -3.6), control2: CGPoint(x: -5.2, y: -4.4))
        frontHair.addCurve(to: CGPoint(x: -6.4, y: 0.4), control1: CGPoint(x: -6.7, y: -3.0), control2: CGPoint(x: -6.8, y: -1.3))
        frontHair.closeSubpath()

        ctx.setFillColor(hairWhite)
        ctx.addPath(frontHair)
        ctx.fillPath()
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.95)
        ctx.setLineJoin(.round)
        ctx.addPath(frontHair)
        ctx.strokePath()

        // 7. Signature Black Crisscross X-Hairpin neatly inside Left Side Lock!
        ctx.saveGState()
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.8)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: -5.7, y: -2.0))
        ctx.addLine(to: CGPoint(x: -4.1, y: -3.1))
        ctx.move(to: CGPoint(x: -5.7, y: -3.1))
        ctx.addLine(to: CGPoint(x: -4.1, y: -2.0))
        ctx.strokePath()
        ctx.restoreGState()

        // 8. Delicate Wispy Stray Side Hairs (subtle pale silver glint so visible on OLED black!)
        ctx.saveGState()
        ctx.setStrokeColor(CGColor(red: 0.85, green: 0.88, blue: 0.96, alpha: 0.72))
        ctx.setLineWidth(0.55)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: -6.2, y: 2.2))
        ctx.addQuadCurve(to: CGPoint(x: -8.3 - hairSway * 0.4, y: 3.1), control: CGPoint(x: -7.2, y: 1.9))
        ctx.move(to: CGPoint(x: 6.2, y: 2.0))
        ctx.addQuadCurve(to: CGPoint(x: 8.1 + hairSway * 0.3, y: 1.2), control: CGPoint(x: 7.2, y: 2.3))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawChibiEar(
        in ctx: CGContext,
        anchor: CGPoint,
        tip: CGPoint,
        innerBase: CGPoint,
        angle: CGFloat
    ) {
        ctx.saveGState()
        ctx.translateBy(x: anchor.x, y: anchor.y)
        ctx.rotate(by: angle)
        ctx.translateBy(x: -anchor.x, y: -anchor.y)

        let ear = CGMutablePath()
        ear.move(to: anchor)
        ear.addQuadCurve(to: tip, control: CGPoint(x: (anchor.x + tip.x) * 0.5, y: (anchor.y + tip.y) * 0.52))
        ear.addQuadCurve(to: innerBase, control: CGPoint(x: (innerBase.x + tip.x) * 0.5, y: (innerBase.y + tip.y) * 0.52))
        ear.closeSubpath()

        ctx.setFillColor(hairWhite)
        ctx.addPath(ear)
        ctx.fillPath()
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.95)
        ctx.setLineJoin(.round)
        ctx.addPath(ear)
        ctx.strokePath()

        // Soft pink inner ear
        let cx = (anchor.x + tip.x + innerBase.x) / 3.0
        let cy = (anchor.y + tip.y + innerBase.y) / 3.0
        func pull(_ pt: CGPoint, _ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + (pt.x - cx) * t, y: cy + (pt.y - cy) * t)
        }
        let inner = CGMutablePath()
        inner.move(to: pull(anchor, 0.54))
        inner.addLine(to: pull(tip, 0.58))
        inner.addLine(to: pull(innerBase, 0.54))
        inner.closeSubpath()
        ctx.setFillColor(earPink)
        ctx.addPath(inner)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawExpressionFace(_ expression: ShiroExpression, in ctx: CGContext) {
        let leftEyeX: CGFloat = -2.0
        let rightEyeX: CGFloat = 2.4
        let eyeY: CGFloat = -1.1

        switch expression {
        case .sleepyCalm, .focusedGame:
            // Signature half-lidded dark charcoal anime eyes (jitome)!
            for ex in [leftEyeX, rightEyeX] {
                ctx.saveGState()
                ctx.clip(to: CGRect(x: ex - 1.8, y: eyeY - 1.6, width: 3.6, height: 2.2))
                ctx.setFillColor(irisDark)
                ctx.fillEllipse(in: CGRect(x: ex - 1.4, y: eyeY - 1.4, width: 2.8, height: 2.4))
                ctx.setFillColor(irisLight)
                ctx.fillEllipse(in: CGRect(x: ex - 0.9, y: eyeY - 1.2, width: 1.8, height: 0.9))
                ctx.restoreGState()

                ctx.setStrokeColor(inkColor)
                ctx.setLineWidth(1.0)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: ex - 1.7, y: eyeY + 0.55))
                ctx.addLine(to: CGPoint(x: ex + 1.7, y: eyeY + 0.55))
                ctx.strokePath()
            }
            // Tiny cute dot mouth
            ctx.setFillColor(inkColor)
            ctx.fillEllipse(in: CGRect(x: -0.2, y: -3.5, width: 0.85, height: 0.85))

        case .blink:
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.95)
            ctx.setLineCap(.round)
            for ex in [leftEyeX, rightEyeX] {
                ctx.move(to: CGPoint(x: ex - 1.5, y: eyeY - 0.2))
                ctx.addLine(to: CGPoint(x: ex + 1.5, y: eyeY - 0.2))
            }
            ctx.strokePath()
            ctx.setFillColor(inkColor)
            ctx.fillEllipse(in: CGRect(x: -0.2, y: -3.5, width: 0.85, height: 0.85))

        case .happy:
            // Happy curved ^ ^ eyes + sweet little cat smile (w)
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(1.0)
            ctx.setLineCap(.round)
            for ex in [leftEyeX, rightEyeX] {
                ctx.move(to: CGPoint(x: ex - 1.5, y: eyeY - 0.4))
                ctx.addQuadCurve(to: CGPoint(x: ex + 1.5, y: eyeY - 0.4), control: CGPoint(x: ex, y: eyeY + 1.2))
            }
            // Tiny joyful cat smile
            ctx.move(to: CGPoint(x: -1.1, y: -3.0))
            ctx.addQuadCurve(to: CGPoint(x: 0.2, y: -3.0), control: CGPoint(x: -0.45, y: -3.8))
            ctx.addQuadCurve(to: CGPoint(x: 1.5, y: -3.0), control: CGPoint(x: 0.85, y: -3.8))
            ctx.strokePath()

        case .eating:
            // Sparkling happy eyes + munching mouth
            for ex in [leftEyeX, rightEyeX] {
                ctx.setFillColor(irisDark)
                ctx.fillEllipse(in: CGRect(x: ex - 1.3, y: eyeY - 1.3, width: 2.6, height: 2.5))
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.95))
                ctx.fillEllipse(in: CGRect(x: ex - 0.5, y: eyeY + 0.1, width: 0.9, height: 0.9))
            }
            ctx.setFillColor(CGColor(red: 0.92, green: 0.42, blue: 0.52, alpha: 1.0))
            ctx.fillEllipse(in: CGRect(x: -0.6, y: -3.7, width: 1.7, height: 1.3))

        case .angry:
            // Sharp angled grumpy anime eyes + angry brows + pouty frown!
            for (idx, ex) in [leftEyeX, rightEyeX].enumerated() {
                ctx.setFillColor(irisDark)
                ctx.fillEllipse(in: CGRect(x: ex - 1.2, y: eyeY - 1.2, width: 2.4, height: 2.0))
                ctx.setStrokeColor(inkColor)
                ctx.setLineWidth(1.05)
                ctx.setLineCap(.round)
                if idx == 0 {
                    ctx.move(to: CGPoint(x: ex - 1.6, y: eyeY + 1.1))
                    ctx.addLine(to: CGPoint(x: ex + 1.5, y: eyeY + 0.2))
                } else {
                    ctx.move(to: CGPoint(x: ex - 1.5, y: eyeY + 0.2))
                    ctx.addLine(to: CGPoint(x: ex + 1.6, y: eyeY + 1.1))
                }
                ctx.strokePath()
            }
            // Grumpy pouty frown arc
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.95)
            ctx.move(to: CGPoint(x: -1.1, y: -3.5))
            ctx.addQuadCurve(to: CGPoint(x: 1.4, y: -3.5), control: CGPoint(x: 0.15, y: -2.4))
            ctx.strokePath()

        case .sulking:
            // Moody sideways glance + tiny sulk line
            for ex in [leftEyeX, rightEyeX] {
                ctx.setFillColor(irisDark)
                ctx.fillEllipse(in: CGRect(x: ex - 1.5, y: eyeY - 1.2, width: 2.2, height: 2.0))
                ctx.setStrokeColor(inkColor)
                ctx.setLineWidth(0.95)
                ctx.move(to: CGPoint(x: ex - 1.5, y: eyeY + 0.6))
                ctx.addLine(to: CGPoint(x: ex + 1.5, y: eyeY + 0.6))
                ctx.strokePath()
            }
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.85)
            ctx.move(to: CGPoint(x: -0.7, y: -3.3))
            ctx.addLine(to: CGPoint(x: 1.0, y: -3.3))
            ctx.strokePath()

        case .surprised:
            // Wide O_O round eyes + tiny 'o' mouth
            for ex in [leftEyeX, rightEyeX] {
                ctx.setFillColor(irisDark)
                ctx.fillEllipse(in: CGRect(x: ex - 1.4, y: eyeY - 1.4, width: 2.8, height: 2.8))
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
                ctx.fillEllipse(in: CGRect(x: ex - 0.6, y: eyeY + 0.2, width: 0.85, height: 0.85))
            }
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.85)
            ctx.strokeEllipse(in: CGRect(x: -0.6, y: -3.8, width: 1.6, height: 1.6))

        case .sleeping:
            // Peaceful downward-curved sleeping lashes
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.95)
            ctx.setLineCap(.round)
            for ex in [leftEyeX, rightEyeX] {
                ctx.move(to: CGPoint(x: ex - 1.5, y: eyeY + 0.1))
                ctx.addQuadCurve(to: CGPoint(x: ex + 1.5, y: eyeY + 0.1), control: CGPoint(x: ex, y: eyeY - 1.1))
            }
            ctx.strokePath()
            ctx.setFillColor(inkColor)
            ctx.fillEllipse(in: CGRect(x: -0.1, y: -3.4, width: 0.8, height: 0.8))
        }
    }

    private static func drawRoundedLimb(
        from start: CGPoint,
        to end: CGPoint,
        width: CGFloat,
        fill: CGColor,
        in ctx: CGContext
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(width + 1.4)
        ctx.move(to: start)
        ctx.addLine(to: end)
        ctx.strokePath()

        ctx.setStrokeColor(fill)
        ctx.setLineWidth(width)
        ctx.move(to: start)
        ctx.addLine(to: end)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Props, Snacks, Ball, Firefly & Particles

    private static func drawMiniConsole(origin: CGPoint, elapsed: Double, in ctx: CGContext) {
        let pulse = CGFloat(0.75 + 0.25 * sin(elapsed * 8.0))
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)

        // Tiny glowing handheld screen (pastel pink + cyan Joy-Cons!)
        ctx.setFillColor(CGColor(red: 0.55, green: 0.92, blue: 1.0, alpha: 0.28 * pulse))
        ctx.fillEllipse(in: CGRect(x: -4.5, y: -2.0, width: 9.0, height: 6.5))

        // Left & right pastel controllers
        ctx.setFillColor(CGColor(red: 0.45, green: 0.88, blue: 1.0, alpha: 1.0))
        ctx.fill(CGRect(x: -3.6, y: -1.4, width: 1.4, height: 3.0))
        ctx.setFillColor(CGColor(red: 1.0, green: 0.62, blue: 0.78, alpha: 1.0))
        ctx.fill(CGRect(x: 2.2, y: -1.4, width: 1.4, height: 3.0))
        // Glowing screen center
        ctx.setFillColor(CGColor(red: 0.85, green: 0.97, blue: 1.0, alpha: 0.95))
        ctx.fill(CGRect(x: -2.2, y: -1.3, width: 4.4, height: 2.8))
        ctx.restoreGState()
    }

    private static func drawHeldSnack(kind: SnackKind, origin: CGPoint, in ctx: CGContext) {
        drawSnackShape(kind: kind, cx: origin.x, cy: origin.y, scale: 0.82, in: ctx)
    }

    private static func drawFloorShadow(cx: CGFloat, groundY: CGFloat, jumpY: CGFloat, isLying: Bool, in ctx: CGContext) {
        let scale = max(0.45, 1.0 - jumpY / 20.0)
        let w: CGFloat = (isLying ? 24.0 : 14.0) * scale
        ctx.setFillColor(CGColor(red: 0.48, green: 0.46, blue: 0.66, alpha: 0.28 * scale))
        ctx.fillEllipse(in: CGRect(x: cx - w * 0.5, y: max(0.6, groundY - 0.5), width: w, height: 2.2))
    }

    private static func drawSnack(_ snack: SnackItem, elapsed: Double, in ctx: CGContext) {
        let bob = (snack.y <= 2.3) ? CGFloat(sin(elapsed * 4.8 + snack.age) * 0.6) : 0.0
        let cx = CGFloat(snack.x)
        let cy = CGFloat(snack.y) + 3.2 + bob

        // Warm soft aura so treats pop against dark OLED
        ctx.setFillColor(CGColor(red: 1.0, green: 0.88, blue: 0.62, alpha: 0.20))
        ctx.fillEllipse(in: CGRect(x: cx - 6.0, y: cy - 4.5, width: 12.0, height: 9.0))

        drawSnackShape(kind: snack.kind, cx: cx, cy: cy, scale: 1.0, in: ctx)
    }

    private static func drawSnackShape(kind: SnackKind, cx: CGFloat, cy: CGFloat, scale: CGFloat, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.scaleBy(x: scale, y: scale)

        switch kind {
        case .taiyaki:
            // Golden-brown Japanese fish pastry!
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: -2.2, y: 0))
            tail.addLine(to: CGPoint(x: -5.0, y: 2.2))
            tail.addLine(to: CGPoint(x: -5.0, y: -2.2))
            tail.closeSubpath()
            ctx.setFillColor(CGColor(red: 0.84, green: 0.56, blue: 0.26, alpha: 1.0))
            ctx.addPath(tail)
            ctx.fillPath()

            ctx.setFillColor(CGColor(red: 0.94, green: 0.68, blue: 0.34, alpha: 1.0))
            ctx.fillEllipse(in: CGRect(x: -3.2, y: -2.6, width: 7.4, height: 5.2))
            ctx.setStrokeColor(CGColor(red: 0.54, green: 0.32, blue: 0.14, alpha: 1.0))
            ctx.setLineWidth(0.7)
            ctx.strokeEllipse(in: CGRect(x: -3.2, y: -2.6, width: 7.4, height: 5.2))
            // Tiny eye
            ctx.setFillColor(inkColor)
            ctx.fillEllipse(in: CGRect(x: 2.0, y: 0.1, width: 0.9, height: 0.9))

        case .dango:
            // Iconic Japanese 3-color Hanami Dango skewer (pink, white, matcha green)
            ctx.setStrokeColor(CGColor(red: 0.78, green: 0.62, blue: 0.42, alpha: 1.0))
            ctx.setLineWidth(0.9)
            ctx.move(to: CGPoint(x: -5.0, y: -2.4))
            ctx.addLine(to: CGPoint(x: 4.5, y: 2.4))
            ctx.strokePath()

            let balls: [(CGFloat, CGFloat, CGColor)] = [
                (-2.4, -1.1, CGColor(red: 0.58, green: 0.85, blue: 0.55, alpha: 1.0)),
                (0.2, 0.2, CGColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1.0)),
                (2.8, 1.5, CGColor(red: 1.0, green: 0.68, blue: 0.80, alpha: 1.0))
            ]
            for (bx, by, col) in balls {
                ctx.setFillColor(col)
                ctx.fillEllipse(in: CGRect(x: bx - 1.8, y: by - 1.8, width: 3.6, height: 3.6))
                ctx.setStrokeColor(inkColor)
                ctx.setLineWidth(0.55)
                ctx.strokeEllipse(in: CGRect(x: bx - 1.8, y: by - 1.8, width: 3.6, height: 3.6))
            }

        case .strawberryMilk:
            // Cute pink & white Japanese strawberry milk carton with tiny straw
            ctx.setStrokeColor(CGColor(red: 1.0, green: 0.82, blue: 0.88, alpha: 1.0))
            ctx.setLineWidth(0.8)
            ctx.move(to: CGPoint(x: 0.4, y: 2.8))
            ctx.addLine(to: CGPoint(x: 1.6, y: 4.6))
            ctx.strokePath()

            let body = CGRect(x: -2.6, y: -3.2, width: 5.2, height: 5.6)
            ctx.setFillColor(CGColor(red: 1.0, green: 0.96, blue: 0.98, alpha: 1.0))
            ctx.fill(body)
            ctx.setFillColor(CGColor(red: 1.0, green: 0.58, blue: 0.72, alpha: 1.0))
            ctx.fill(CGRect(x: -2.6, y: -3.2, width: 5.2, height: 2.6))
            ctx.setStrokeColor(inkColor)
            ctx.setLineWidth(0.7)
            ctx.stroke(body)
        }
        ctx.restoreGState()
    }

    private static func drawYarnBall(_ ball: YarnBall, in ctx: CGContext) {
        let color = RGBAColor(hex: ball.colorHex)
        let cx = CGFloat(ball.x)
        let cy = CGFloat(ball.y)
        let r: CGFloat = 3.8

        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)

        // Soft glow
        ctx.setFillColor(CGColor(red: color.r, green: color.g, blue: color.b, alpha: 0.25))
        ctx.fillEllipse(in: CGRect(x: -r - 2.2, y: -r - 2.2, width: (r + 2.2) * 2, height: (r + 2.2) * 2))

        // Main ball
        ctx.rotate(by: CGFloat(ball.rotation))
        ctx.setFillColor(CGColor(red: color.r, green: color.g, blue: color.b, alpha: 1.0))
        ctx.fillEllipse(in: CGRect(x: -r, y: -r, width: r * 2, height: r * 2))

        // Yarn criss-cross thread lines
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.45))
        ctx.setLineWidth(0.75)
        ctx.move(to: CGPoint(x: -r + 0.8, y: -1.4))
        ctx.addQuadCurve(to: CGPoint(x: r - 0.8, y: 1.4), control: CGPoint(x: 0, y: 2.2))
        ctx.move(to: CGPoint(x: -1.4, y: -r + 0.8))
        ctx.addQuadCurve(to: CGPoint(x: 1.8, y: r - 0.8), control: CGPoint(x: 1.6, y: 0))
        ctx.strokePath()

        ctx.setStrokeColor(inkColor)
        ctx.setLineWidth(0.75)
        ctx.strokeEllipse(in: CGRect(x: -r, y: -r, width: r * 2, height: r * 2))
        ctx.restoreGState()
    }

    private static func drawPointerFirefly(x: CGFloat, elapsed: Double, in ctx: CGContext) {
        let pulse = CGFloat(0.78 + 0.22 * sin(elapsed * 9.0))
        let y: CGFloat = 12.0 + CGFloat(sin(elapsed * 5.5) * 2.0)

        let outerR: CGFloat = 6.8 * pulse
        ctx.setFillColor(CGColor(red: 1.0, green: 0.62, blue: 0.78, alpha: 0.25))
        ctx.fillEllipse(in: CGRect(x: x - outerR, y: y - outerR, width: outerR * 2, height: outerR * 2))

        let midR: CGFloat = 3.2
        ctx.setFillColor(CGColor(red: 1.0, green: 0.76, blue: 0.88, alpha: 0.75))
        ctx.fillEllipse(in: CGRect(x: x - midR, y: y - midR, width: midR * 2, height: midR * 2))

        let coreR: CGFloat = 1.5
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: x - coreR, y: y - coreR, width: coreR * 2, height: coreR * 2))
    }

    private static func drawAmbientMotes(simulation: ShiroSimulation, in ctx: CGContext) {
        switch simulation.theme {
        case .sakuraNight:
            for m in simulation.ambientMotes {
                ctx.saveGState()
                ctx.translateBy(x: CGFloat(m.x), y: CGFloat(m.y))
                ctx.rotate(by: CGFloat(m.phase))
                let s = CGFloat(m.size)
                ctx.setFillColor(CGColor(red: 1.0, green: 0.74, blue: 0.86, alpha: CGFloat(m.alpha)))
                ctx.fillEllipse(in: CGRect(x: -s * 0.7, y: -s * 0.4, width: s * 1.4, height: s * 0.85))
                ctx.restoreGState()
            }
        case .tokyoRain:
            ctx.setLineCap(.round)
            ctx.setLineWidth(0.7)
            for m in simulation.ambientMotes {
                ctx.setStrokeColor(CGColor(red: 0.68, green: 0.84, blue: 1.0, alpha: CGFloat(m.alpha)))
                let x = CGFloat(m.x)
                let y = CGFloat(m.y)
                let len = CGFloat(m.size)
                ctx.move(to: CGPoint(x: x, y: y))
                ctx.addLine(to: CGPoint(x: x + len * 0.24, y: y + len))
                ctx.strokePath()
            }
        case .cozyRoom, .minimalOLED:
            break
        }
    }

    private static func drawParticle(_ p: ShiroParticle, in ctx: CGContext) {
        let alpha = CGFloat(max(0.0, 1.0 - p.progress * p.progress) * p.color.a)
        let color = CGColor(red: p.color.r, green: p.color.g, blue: p.color.b, alpha: alpha)
        let cx = CGFloat(p.x)
        let cy = CGFloat(p.y)

        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)

        switch p.kind {
        case .heart:
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: -2.4))
            path.addCurve(to: CGPoint(x: -2.8, y: 0.6), control1: CGPoint(x: -2.6, y: -0.9), control2: CGPoint(x: -2.8, y: 0.1))
            path.addArc(center: CGPoint(x: -1.4, y: 0.8), radius: 1.4, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addArc(center: CGPoint(x: 1.4, y: 0.8), radius: 1.4, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addCurve(to: CGPoint(x: 0, y: -2.4), control1: CGPoint(x: 2.8, y: 0.1), control2: CGPoint(x: 2.6, y: -0.9))
            path.closeSubpath()
            ctx.setFillColor(color)
            ctx.addPath(path)
            ctx.fillPath()

        case .angerMark:
            // Classic iconic anime 4-bracket cross vein 💢!
            ctx.setStrokeColor(color)
            ctx.setLineWidth(1.25)
            ctx.setLineCap(.round)
            let d: CGFloat = 1.0
            let o: CGFloat = 2.9
            // Top-left bracket
            ctx.move(to: CGPoint(x: -o, y: d))
            ctx.addQuadCurve(to: CGPoint(x: -d, y: o), control: CGPoint(x: -d, y: d))
            // Top-right bracket
            ctx.move(to: CGPoint(x: o, y: d))
            ctx.addQuadCurve(to: CGPoint(x: d, y: o), control: CGPoint(x: d, y: d))
            // Bottom-left bracket
            ctx.move(to: CGPoint(x: -o, y: -d))
            ctx.addQuadCurve(to: CGPoint(x: -d, y: -o), control: CGPoint(x: -d, y: -d))
            // Bottom-right bracket
            ctx.move(to: CGPoint(x: o, y: -d))
            ctx.addQuadCurve(to: CGPoint(x: d, y: -o), control: CGPoint(x: d, y: -d))
            ctx.strokePath()

        case .sparkle:
            let r: CGFloat = 2.6
            let star = CGMutablePath()
            star.move(to: CGPoint(x: 0, y: r))
            star.addQuadCurve(to: CGPoint(x: r, y: 0), control: CGPoint(x: 0.5, y: 0.5))
            star.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: 0.5, y: -0.5))
            star.addQuadCurve(to: CGPoint(x: -r, y: 0), control: CGPoint(x: -0.5, y: -0.5))
            star.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: -0.5, y: 0.5))
            star.closeSubpath()
            ctx.setFillColor(color)
            ctx.addPath(star)
            ctx.fillPath()

        case .sleepZ:
            ctx.setStrokeColor(color)
            ctx.setLineWidth(1.05)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: CGPoint(x: -2.0, y: 2.0))
            ctx.addLine(to: CGPoint(x: 2.0, y: 2.0))
            ctx.addLine(to: CGPoint(x: -2.0, y: -2.0))
            ctx.addLine(to: CGPoint(x: 2.0, y: -2.0))
            ctx.strokePath()

        case .alert:
            ctx.setStrokeColor(color)
            ctx.setLineWidth(1.3)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: 2.8))
            ctx.addLine(to: CGPoint(x: 0, y: -0.5))
            ctx.strokePath()
            ctx.setFillColor(color)
            ctx.fillEllipse(in: CGRect(x: -0.75, y: -2.7, width: 1.5, height: 1.5))

        case .musicNote:
            ctx.setFillColor(color)
            ctx.fillEllipse(in: CGRect(x: -2.1, y: -2.0, width: 2.2, height: 1.6))
            ctx.setStrokeColor(color)
            ctx.setLineWidth(0.9)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -0.1, y: -1.2))
            ctx.addLine(to: CGPoint(x: -0.1, y: 2.5))
            ctx.addQuadCurve(to: CGPoint(x: 2.0, y: 1.2), control: CGPoint(x: 1.4, y: 2.4))
            ctx.strokePath()

        case .gloomDots:
            ctx.setFillColor(color)
            ctx.fillEllipse(in: CGRect(x: -3.2, y: -0.7, width: 1.3, height: 1.3))
            ctx.fillEllipse(in: CGRect(x: -0.65, y: -0.7, width: 1.3, height: 1.3))
            ctx.fillEllipse(in: CGRect(x: 1.9, y: -0.7, width: 1.3, height: 1.3))

        case .sweatDrop:
            ctx.setFillColor(color)
            ctx.fillEllipse(in: CGRect(x: -1.0, y: -1.5, width: 2.0, height: 3.0))

        case .crumb, .dust:
            ctx.setFillColor(color)
            let s: CGFloat = (p.kind == .crumb) ? 1.6 : 2.4
            ctx.fillEllipse(in: CGRect(x: -s * 0.5, y: -s * 0.5, width: s, height: s))
        }

        ctx.restoreGState()
    }

    // MARK: - Mini Icon Helpers (Menu Bar, Control Strip & Preview Header)

    @MainActor
    static func makeMiniShiroIcon(size: CGSize, includeCard: Bool) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        if let ctx = NSGraphicsContext.current?.cgContext {
            ShiroPortraitDrawing.drawAppIcon(in: ctx, size: min(size.width, size.height), includeCard: includeCard)
        }
        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}
