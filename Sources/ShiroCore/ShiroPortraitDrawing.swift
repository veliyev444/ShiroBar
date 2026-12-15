#if canImport(CoreGraphics)
import CoreGraphics
import Foundation

public enum ShiroPortraitDrawing {
    /// Renders the high-resolution macOS app icon (with twilight squircle card) or transparent chibi head icon (for Menu Bar / Control Strip).
    public static func drawAppIcon(in ctx: CGContext, size: CGFloat, includeCard: Bool) {
        ctx.saveGState()
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high

        // Work in a clean 100x100 virtual canvas (Core Graphics origin bottom-left)
        let s = size / 100.0
        ctx.scaleBy(x: s, y: s)

        let cardRect = CGRect(x: 6, y: 6, width: 88, height: 88)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 21, cornerHeight: 21, transform: nil)

        if includeCard {
            drawIconCardBackground(in: ctx, cardPath: cardPath)
            ctx.saveGState()
            ctx.addPath(cardPath)
            ctx.clip()
            ctx.translateBy(x: 0, y: -1.0)
            drawChibiPortrait(in: ctx, showShoulders: true, strokeScale: 1.0, onDarkCard: true)
            ctx.restoreGState()

            // Crisp macOS glass rim highlight above everything
            ctx.saveGState()
            ctx.addPath(cardPath)
            ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.22))
            ctx.setLineWidth(1.3)
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            ctx.saveGState()
            ctx.translateBy(x: 50, y: 50)
            ctx.scaleBy(x: 1.24, y: 1.24)
            ctx.translateBy(x: -50, y: -54)
            drawChibiPortrait(in: ctx, showShoulders: false, strokeScale: 1.45, onDarkCard: false)
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawIconCardBackground(in ctx: CGContext, cardPath: CGPath) {
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()

        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bgColors = [
            CGColor(red: 0.11, green: 0.11, blue: 0.21, alpha: 1.0),
            CGColor(red: 0.19, green: 0.15, blue: 0.30, alpha: 1.0),
            CGColor(red: 0.12, green: 0.11, blue: 0.20, alpha: 1.0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.52, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 10, y: 94), end: CGPoint(x: 90, y: 6), options: [])
        }

        // Soft warm sakura-lavender halo behind Shiro
        let glowColors = [
            CGColor(red: 1.0, green: 0.74, blue: 0.86, alpha: 0.38),
            CGColor(red: 0.66, green: 0.56, blue: 0.96, alpha: 0.16),
            CGColor(red: 0.12, green: 0.11, blue: 0.20, alpha: 0.0)
        ] as CFArray
        if let radial = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 0.50, 1.0]) {
            ctx.drawRadialGradient(
                radial,
                startCenter: CGPoint(x: 50, y: 54),
                startRadius: 4,
                endCenter: CGPoint(x: 50, y: 54),
                endRadius: 45,
                options: []
            )
        }

        // Subtle anime sparkles & sakura petals
        drawTinyStar(in: ctx, cx: 18, cy: 81, r: 3.0, color: CGColor(red: 1.0, green: 0.95, blue: 0.78, alpha: 0.90))
        drawTinyStar(in: ctx, cx: 83, cy: 79, r: 2.4, color: CGColor(red: 0.86, green: 0.93, blue: 1.0, alpha: 0.85))
        drawTinyStar(in: ctx, cx: 16, cy: 48, r: 1.6, color: CGColor(red: 1.0, green: 0.80, blue: 0.89, alpha: 0.76))

        drawSakuraPetal(in: ctx, cx: 82, cy: 26, angle: 0.52, scale: 1.15, alpha: 0.82)
        drawSakuraPetal(in: ctx, cx: 18, cy: 24, angle: -0.55, scale: 0.92, alpha: 0.72)

        ctx.restoreGState()
    }

    private static func drawTinyStar(in ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, color: CGColor) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy + r))
        p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + r * 0.18, y: cy + r * 0.18))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx + r * 0.18, y: cy - r * 0.18))
        p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - r * 0.18, y: cy - r * 0.18))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx - r * 0.18, y: cy + r * 0.18))
        p.closeSubpath()
        ctx.setFillColor(color)
        ctx.addPath(p)
        ctx.fillPath()
    }

    private static func drawSakuraPetal(in ctx: CGContext, cx: CGFloat, cy: CGFloat, angle: CGFloat, scale: CGFloat, alpha: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: scale, y: scale)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: -3.2))
        p.addCurve(to: CGPoint(x: 0, y: 3.2), control1: CGPoint(x: 3.2, y: -1.6), control2: CGPoint(x: 2.8, y: 2.4))
        p.addCurve(to: CGPoint(x: 0, y: -3.2), control1: CGPoint(x: -2.8, y: 2.4), control2: CGPoint(x: -3.2, y: -1.6))
        ctx.setFillColor(CGColor(red: 1.0, green: 0.74, blue: 0.85, alpha: alpha))
        ctx.addPath(p)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawChibiPortrait(in ctx: CGContext, showShoulders: Bool, strokeScale: CGFloat, onDarkCard: Bool) {
        let ink = CGColor(red: 0.11, green: 0.12, blue: 0.16, alpha: 1.0)
        let whiteHair = CGColor(red: 0.975, green: 0.985, blue: 1.0, alpha: 1.0)
        let hairShadow = CGColor(red: 0.85, green: 0.88, blue: 0.94, alpha: 1.0)
        let hairLineShade = CGColor(red: 0.72, green: 0.77, blue: 0.85, alpha: 0.85)
        let skin = CGColor(red: 1.0, green: 0.945, blue: 0.92, alpha: 1.0)
        let skinShadow = CGColor(red: 0.91, green: 0.78, blue: 0.75, alpha: 1.0)
        let earPink = CGColor(red: 0.98, green: 0.72, blue: 0.79, alpha: 1.0)

        let lineW = 1.9 * strokeScale

        // 1. Optional Oversized White T-Shirt Shoulders
        if showShoulders {
            let shirt = CGMutablePath()
            shirt.move(to: CGPoint(x: 29, y: 4))
            shirt.addCurve(to: CGPoint(x: 41.5, y: 27.5), control1: CGPoint(x: 31, y: 15), control2: CGPoint(x: 35, y: 24))
            shirt.addLine(to: CGPoint(x: 58.5, y: 27.5))
            shirt.addCurve(to: CGPoint(x: 71, y: 4), control1: CGPoint(x: 65, y: 24), control2: CGPoint(x: 69, y: 15))
            shirt.closeSubpath()

            ctx.setFillColor(whiteHair)
            ctx.addPath(shirt)
            ctx.fillPath()
            ctx.setStrokeColor(ink)
            ctx.setLineWidth(lineW)
            ctx.setLineJoin(.round)
            ctx.addPath(shirt)
            ctx.strokePath()

            // Collar trim
            let collar = CGMutablePath()
            collar.move(to: CGPoint(x: 42.5, y: 27.2))
            collar.addQuadCurve(to: CGPoint(x: 57.5, y: 27.2), control: CGPoint(x: 50, y: 22.0))
            ctx.setStrokeColor(hairShadow)
            ctx.setLineWidth(2.4)
            ctx.addPath(collar)
            ctx.strokePath()

            // Cute chibi neck
            ctx.setFillColor(skinShadow)
            ctx.fill(CGRect(x: 45.6, y: 25.5, width: 8.8, height: 9.0))
            ctx.setStrokeColor(ink)
            ctx.setLineWidth(lineW * 0.75)
            ctx.move(to: CGPoint(x: 45.6, y: 26.5))
            ctx.addLine(to: CGPoint(x: 45.6, y: 34.0))
            ctx.move(to: CGPoint(x: 54.4, y: 26.5))
            ctx.addLine(to: CGPoint(x: 54.4, y: 34.0))
            ctx.strokePath()
        }

        // 2. Fluffy Bob Back Hair Layer
        let backHair = CGMutablePath()
        backHair.move(to: CGPoint(x: 23, y: 55))
        backHair.addCurve(to: CGPoint(x: 50, y: 84.5), control1: CGPoint(x: 22.5, y: 74), control2: CGPoint(x: 34.5, y: 84.5))
        backHair.addCurve(to: CGPoint(x: 77, y: 55), control1: CGPoint(x: 65.5, y: 84.5), control2: CGPoint(x: 77.5, y: 74))
        backHair.addCurve(to: CGPoint(x: 79.5, y: 37.5), control1: CGPoint(x: 78.5, y: 47), control2: CGPoint(x: 80.5, y: 42))
        backHair.addCurve(to: CGPoint(x: 67, y: 36), control1: CGPoint(x: 74.5, y: 35.5), control2: CGPoint(x: 71, y: 35.5))
        backHair.addLine(to: CGPoint(x: 33, y: 36))
        backHair.addCurve(to: CGPoint(x: 20.5, y: 37.5), control1: CGPoint(x: 29, y: 35.5), control2: CGPoint(x: 25.5, y: 35.5))
        backHair.addCurve(to: CGPoint(x: 23, y: 55), control1: CGPoint(x: 19.5, y: 42), control2: CGPoint(x: 21.5, y: 47))
        backHair.closeSubpath()

        ctx.setFillColor(hairShadow)
        ctx.addPath(backHair)
        ctx.fillPath()
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(lineW)
        ctx.setLineJoin(.round)
        ctx.addPath(backHair)
        ctx.strokePath()

        // 3. Cute Fluffy Cat Ears (with pastel pink inner ears & fur fluff!)
        drawFluffyCatEar(
            in: ctx,
            outerBase: CGPoint(x: 24.5, y: 69),
            tip: CGPoint(x: 20.5, y: 88.5),
            innerBase: CGPoint(x: 40.5, y: 81.5),
            isLeft: true,
            fill: whiteHair,
            innerPink: earPink,
            ink: ink,
            lineW: lineW
        )
        drawFluffyCatEar(
            in: ctx,
            outerBase: CGPoint(x: 75.5, y: 69),
            tip: CGPoint(x: 79.5, y: 88.5),
            innerBase: CGPoint(x: 59.5, y: 81.5),
            isLeft: false,
            fill: whiteHair,
            innerPink: earPink,
            ink: ink,
            lineW: lineW
        )

        // 4. Soft Chibi Face
        let facePath = CGMutablePath()
        facePath.move(to: CGPoint(x: 29.5, y: 54))
        facePath.addCurve(to: CGPoint(x: 50, y: 32.5), control1: CGPoint(x: 29.5, y: 39.5), control2: CGPoint(x: 38, y: 32.5))
        facePath.addCurve(to: CGPoint(x: 70.5, y: 54), control1: CGPoint(x: 62, y: 32.5), control2: CGPoint(x: 70.5, y: 39.5))
        facePath.addCurve(to: CGPoint(x: 50, y: 74), control1: CGPoint(x: 70.5, y: 67.5), control2: CGPoint(x: 62, y: 74))
        facePath.addCurve(to: CGPoint(x: 29.5, y: 54), control1: CGPoint(x: 38, y: 74), control2: CGPoint(x: 29.5, y: 67.5))
        facePath.closeSubpath()

        ctx.setFillColor(skin)
        ctx.addPath(facePath)
        ctx.fillPath()
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(lineW * 0.88)
        ctx.addPath(facePath)
        ctx.strokePath()

        // 5. Soft Pink Cheek Blush
        ctx.setFillColor(CGColor(red: 1.0, green: 0.60, blue: 0.72, alpha: 0.48))
        ctx.fillEllipse(in: CGRect(x: 31.2, y: 41.2, width: 9.2, height: 4.6))
        ctx.fillEllipse(in: CGRect(x: 59.6, y: 41.2, width: 9.2, height: 4.6))

        // 6. Signature Sleepy Half-Lidded Anime Eyes (jitome)
        drawSleepyEye(in: ctx, centerX: 40.4, centerY: 48.2, isLeft: true, ink: ink, strokeScale: strokeScale)
        drawSleepyEye(in: ctx, centerX: 59.6, centerY: 48.2, isLeft: false, ink: ink, strokeScale: strokeScale)

        // 7. Tiny Cute Dot Mouth
        ctx.setFillColor(ink)
        ctx.fillEllipse(in: CGRect(x: 49.0, y: 38.0, width: 2.1, height: 1.9))

        // 8. Soft Curved Anime Bangs & Fluffy Bob Front Hair (matching reference art!)
        let frontHair = CGMutablePath()
        frontHair.move(to: CGPoint(x: 23.0, y: 56))
        frontHair.addCurve(to: CGPoint(x: 50, y: 85.0), control1: CGPoint(x: 22.8, y: 75.5), control2: CGPoint(x: 35, y: 85.2))
        frontHair.addCurve(to: CGPoint(x: 77.0, y: 56), control1: CGPoint(x: 65, y: 85.2), control2: CGPoint(x: 77.2, y: 75.5))
        // Right fluffy cheek lock
        frontHair.addCurve(to: CGPoint(x: 74.5, y: 34.5), control1: CGPoint(x: 78.8, y: 47), control2: CGPoint(x: 77.8, y: 38.5))
        frontHair.addCurve(to: CGPoint(x: 67.6, y: 48.5), control1: CGPoint(x: 70.6, y: 39), control2: CGPoint(x: 69.2, y: 44))
        frontHair.addLine(to: CGPoint(x: 66.2, y: 55.5))
        // Soft curved bangs hanging gently down to the lash line (small slender gaps, NOT spiky triangles!)
        frontHair.addCurve(to: CGPoint(x: 63.0, y: 52.0), control1: CGPoint(x: 65.2, y: 52.5), control2: CGPoint(x: 64.0, y: 52.0))
        frontHair.addQuadCurve(to: CGPoint(x: 60.8, y: 59.5), control: CGPoint(x: 61.8, y: 55.5))
        frontHair.addQuadCurve(to: CGPoint(x: 57.2, y: 51.6), control: CGPoint(x: 59.4, y: 55.0))
        frontHair.addCurve(to: CGPoint(x: 51.8, y: 51.8), control1: CGPoint(x: 55.4, y: 51.4), control2: CGPoint(x: 53.5, y: 51.5))
        frontHair.addQuadCurve(to: CGPoint(x: 50.0, y: 59.8), control: CGPoint(x: 50.8, y: 55.8))
        frontHair.addQuadCurve(to: CGPoint(x: 47.6, y: 51.6), control: CGPoint(x: 49.0, y: 55.6))
        frontHair.addCurve(to: CGPoint(x: 41.2, y: 51.8), control1: CGPoint(x: 45.4, y: 51.4), control2: CGPoint(x: 43.2, y: 51.5))
        frontHair.addQuadCurve(to: CGPoint(x: 38.8, y: 59.2), control: CGPoint(x: 39.8, y: 55.4))
        frontHair.addQuadCurve(to: CGPoint(x: 34.4, y: 52.2), control: CGPoint(x: 36.8, y: 55.2))
        frontHair.addLine(to: CGPoint(x: 32.8, y: 45.5))
        // Left fluffy cheek lock (holds the X-hairpin neatly inside!)
        frontHair.addCurve(to: CGPoint(x: 27.2, y: 31.5), control1: CGPoint(x: 32.2, y: 38.5), control2: CGPoint(x: 29.8, y: 33.5))
        frontHair.addCurve(to: CGPoint(x: 23.0, y: 56), control1: CGPoint(x: 22.8, y: 38.5), control2: CGPoint(x: 22.2, y: 47.0))
        frontHair.closeSubpath()

        ctx.setFillColor(whiteHair)
        ctx.addPath(frontHair)
        ctx.fillPath()

        // Delicate anime hair strand shading lines on crown & bangs
        ctx.saveGState()
        ctx.setStrokeColor(hairLineShade)
        ctx.setLineWidth(1.0 * strokeScale)
        ctx.setLineCap(.round)
        let strand1 = CGMutablePath()
        strand1.move(to: CGPoint(x: 44.5, y: 78.5))
        strand1.addQuadCurve(to: CGPoint(x: 41.5, y: 62.0), control: CGPoint(x: 42.5, y: 70.0))
        let strand2 = CGMutablePath()
        strand2.move(to: CGPoint(x: 56.0, y: 78.0))
        strand2.addQuadCurve(to: CGPoint(x: 59.2, y: 62.5), control: CGPoint(x: 58.2, y: 70.0))
        ctx.addPath(strand1)
        ctx.addPath(strand2)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.setStrokeColor(ink)
        ctx.setLineWidth(lineW)
        ctx.setLineJoin(.round)
        ctx.addPath(frontHair)
        ctx.strokePath()

        // 9. Soft Eyebrows faintly visible over bangs (authentic anime charm!)
        ctx.saveGState()
        ctx.setStrokeColor(CGColor(red: 0.14, green: 0.15, blue: 0.20, alpha: 0.65))
        ctx.setLineWidth(1.1 * strokeScale)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 36.2, y: 56.2))
        ctx.addQuadCurve(to: CGPoint(x: 43.2, y: 57.0), control: CGPoint(x: 39.8, y: 57.6))
        ctx.move(to: CGPoint(x: 56.8, y: 57.0))
        ctx.addQuadCurve(to: CGPoint(x: 63.8, y: 56.2), control: CGPoint(x: 60.2, y: 57.6))
        ctx.strokePath()
        ctx.restoreGState()

        // 10. Signature Black Crisscross X-Hairpin neatly tucked INSIDE the left cheek lock!
        ctx.saveGState()
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(1.7 * strokeScale)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 24.4, y: 44.2))
        ctx.addLine(to: CGPoint(x: 31.6, y: 39.6))
        ctx.move(to: CGPoint(x: 24.6, y: 39.8))
        ctx.addLine(to: CGPoint(x: 31.6, y: 43.8))
        ctx.strokePath()
        ctx.restoreGState()

        // 11. Delicate Wispy Stray Side Hairs (soft silver-white tint on dark card so they gleam!)
        ctx.saveGState()
        let wispColor = onDarkCard ? CGColor(red: 0.88, green: 0.90, blue: 0.98, alpha: 0.72) : ink
        ctx.setStrokeColor(wispColor)
        ctx.setLineWidth(1.15 * strokeScale)
        ctx.setLineCap(.round)
        let leftWisp = CGMutablePath()
        leftWisp.move(to: CGPoint(x: 24.5, y: 67.5))
        leftWisp.addQuadCurve(to: CGPoint(x: 14.5, y: 71.0), control: CGPoint(x: 19.0, y: 66.2))
        let rightWisp = CGMutablePath()
        rightWisp.move(to: CGPoint(x: 75.5, y: 66.8))
        rightWisp.addQuadCurve(to: CGPoint(x: 84.5, y: 63.2), control: CGPoint(x: 80.2, y: 68.2))
        ctx.addPath(leftWisp)
        ctx.addPath(rightWisp)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawFluffyCatEar(
        in ctx: CGContext,
        outerBase: CGPoint,
        tip: CGPoint,
        innerBase: CGPoint,
        isLeft: Bool,
        fill: CGColor,
        innerPink: CGColor,
        ink: CGColor,
        lineW: CGFloat
    ) {
        let outer = CGMutablePath()
        outer.move(to: outerBase)
        outer.addQuadCurve(to: tip, control: CGPoint(x: (outerBase.x + tip.x) * 0.5, y: (outerBase.y + tip.y) * 0.52))
        outer.addQuadCurve(to: innerBase, control: CGPoint(x: (innerBase.x + tip.x) * 0.5, y: (innerBase.y + tip.y) * 0.52))
        outer.closeSubpath()

        ctx.setFillColor(fill)
        ctx.addPath(outer)
        ctx.fillPath()
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(lineW)
        ctx.setLineJoin(.round)
        ctx.addPath(outer)
        ctx.strokePath()

        let cx = (outerBase.x + tip.x + innerBase.x) / 3.0
        let cy = (outerBase.y + tip.y + innerBase.y) / 3.0
        func pull(_ pt: CGPoint, _ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + (pt.x - cx) * t, y: cy + (pt.y - cy) * t)
        }
        let inner = CGMutablePath()
        inner.move(to: pull(outerBase, 0.58))
        inner.addLine(to: pull(tip, 0.64))
        inner.addLine(to: pull(innerBase, 0.58))
        inner.closeSubpath()
        ctx.setFillColor(innerPink)
        ctx.addPath(inner)
        ctx.fillPath()

        // Cute tiny white ear fluff tuft overlapping bottom inner edge (like reference drawing!)
        let fluffCenter = CGPoint(x: cx + (isLeft ? 2.4 : -2.4), y: cy - 1.2)
        ctx.setFillColor(fill)
        ctx.fillEllipse(in: CGRect(x: fluffCenter.x - 2.6, y: fluffCenter.y - 2.0, width: 5.2, height: 4.0))
    }

    private static func drawSleepyEye(in ctx: CGContext, centerX: CGFloat, centerY: CGFloat, isLeft: Bool, ink: CGColor, strokeScale: CGFloat) {
        let eyeRect = CGRect(x: centerX - 5.0, y: centerY - 4.7, width: 10.0, height: 8.2)
        ctx.saveGState()
        let clipRect = CGRect(x: centerX - 6.5, y: centerY - 5.8, width: 13.0, height: 7.7)
        ctx.clip(to: clipRect)

        // Charcoal upper iris
        ctx.setFillColor(CGColor(red: 0.21, green: 0.23, blue: 0.29, alpha: 1.0))
        ctx.fillEllipse(in: eyeRect)

        // Soft lighter slate bottom crescent glow
        ctx.setFillColor(CGColor(red: 0.44, green: 0.47, blue: 0.55, alpha: 0.78))
        ctx.fillEllipse(in: CGRect(x: centerX - 3.4, y: centerY - 4.1, width: 6.8, height: 3.1))

        // Crisp bottom eye outline
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(1.35 * strokeScale)
        ctx.strokeEllipse(in: eyeRect)
        ctx.restoreGState()

        // Sleek thick slightly-curved sleepy upper eyelash (signature jitome look!)
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(2.45 * strokeScale)
        ctx.setLineCap(.round)
        let wingX: CGFloat = isLeft ? (centerX - 6.8) : (centerX + 6.8)
        let innerX: CGFloat = isLeft ? (centerX + 5.8) : (centerX - 5.8)
        ctx.move(to: CGPoint(x: wingX, y: centerY + 1.8))
        ctx.addQuadCurve(to: CGPoint(x: innerX, y: centerY + 1.8), control: CGPoint(x: centerX, y: centerY + 2.5))
        ctx.strokePath()
    }
}
#endif
