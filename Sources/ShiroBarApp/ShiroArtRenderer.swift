import AppKit
import CoreGraphics
import Foundation
import ShiroCore

enum ShiroArtRenderer {
    static func draw(simulation: ShiroSimulation, in ctx: CGContext, bounds: CGRect) {
        ShiroTouchBarDrawing.draw(simulation: simulation, in: ctx, bounds: bounds)
    }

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
