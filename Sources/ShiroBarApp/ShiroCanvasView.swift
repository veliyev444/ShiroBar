import AppKit
import Foundation
import ShiroCore

@MainActor
final class ShiroCanvasView: NSView {
    let simulation: ShiroSimulation
    let isTouchBarSurface: Bool
    var onVisibilityChange: ((Bool) -> Void)?

    private var preferredTouchBarWidth: CGFloat
    private var activeTouchIdentity: NSObjectProtocol?
    private var touchStartPoint: NSPoint = .zero
    private var touchStartTime: TimeInterval = 0
    private var touchDidDrag: Bool = false

    private var mouseStartPoint: NSPoint = .zero
    private var mouseStartTime: TimeInterval = 0
    private var mouseDidDrag: Bool = false

    init(
        simulation: ShiroSimulation,
        isTouchBarSurface: Bool,
        preferredWidth: CGFloat = 1085.0
    ) {
        self.simulation = simulation
        self.isTouchBarSurface = isTouchBarSurface
        self.preferredTouchBarWidth = preferredWidth
        super.init(frame: NSRect(x: 0, y: 0, width: preferredWidth, height: 30.0))

        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay

        if isTouchBarSurface {
            allowedTouchTypes = [.direct]
            wantsRestingTouches = false
            translatesAutoresizingMaskIntoConstraints = false
            setContentHuggingPriority(.init(rawValue: 1), for: .horizontal)
            setContentCompressionResistancePriority(.init(rawValue: 1), for: .horizontal)
            setContentHuggingPriority(.required, for: .vertical)
            setContentCompressionResistancePriority(.required, for: .vertical)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var intrinsicContentSize: NSSize {
        if isTouchBarSurface {
            return NSSize(width: preferredTouchBarWidth, height: 30.0)
        }
        return NSSize(width: NSView.noIntrinsicMetric, height: 30.0)
    }

    override var isOpaque: Bool { true }

    override func layout() {
        super.layout()
        if isTouchBarSurface && bounds.width > 120.0 {
            simulation.updateStageWidth(Double(bounds.width))
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        let visible = (window != nil)
        if visible && isTouchBarSurface && bounds.width > 120.0 {
            simulation.updateStageWidth(Double(bounds.width))
        }
        onVisibilityChange?(visible)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        if isTouchBarSurface {
            if bounds.width > 120.0 {
                simulation.updateStageWidth(Double(bounds.width))
            }
            ShiroArtRenderer.draw(simulation: simulation, in: ctx, bounds: bounds)
        } else {
            let logicalRect = CGRect(x: 0, y: 0, width: simulation.stageWidth, height: simulation.stageHeight)
            ctx.saveGState()
            let scaleX = bounds.width / max(1.0, logicalRect.width)
            let scaleY = bounds.height / max(1.0, logicalRect.height)
            ctx.scaleBy(x: scaleX, y: scaleY)
            ShiroArtRenderer.draw(simulation: simulation, in: ctx, bounds: logicalRect)
            ctx.restoreGState()
        }
    }

    // MARK: - Touch Bar Direct Touch Events

    override func touchesBegan(with event: NSEvent) {
        guard isTouchBarSurface else {
            super.touchesBegan(with: event)
            return
        }
        guard let touch = event.touches(matching: .began, in: self).first else { return }
        if activeTouchIdentity == nil {
            activeTouchIdentity = touch.identity
            touchStartPoint = touch.location(in: self)
            touchStartTime = ProcessInfo.processInfo.systemUptime
            touchDidDrag = false
        }
    }

    override func touchesMoved(with event: NSEvent) {
        guard isTouchBarSurface else {
            super.touchesMoved(with: event)
            return
        }
        for touch in event.touches(matching: .moved, in: self) {
            if activeTouchIdentity == nil {
                activeTouchIdentity = touch.identity
                touchStartPoint = touch.location(in: self)
                touchStartTime = ProcessInfo.processInfo.systemUptime
            }
            guard activeTouchIdentity?.isEqual(touch.identity) == true else { continue }
            let pt = touch.location(in: self)
            let dist = abs(pt.x - touchStartPoint.x)
            let held = ProcessInfo.processInfo.systemUptime - touchStartTime
            if dist >= 10.0 || held >= 0.20 {
                touchDidDrag = true
                simulation.handlePointerMove(to: stageX(fromViewX: pt.x))
            }
        }
    }

    override func touchesEnded(with event: NSEvent) {
        guard isTouchBarSurface else {
            super.touchesEnded(with: event)
            return
        }
        for touch in event.touches(matching: .ended, in: self) {
            guard activeTouchIdentity?.isEqual(touch.identity) == true else { continue }
            let pt = touch.location(in: self)
            if touchDidDrag {
                simulation.handlePointerEnd()
            } else {
                simulation.handleTap(at: stageX(fromViewX: pt.x))
            }
            activeTouchIdentity = nil
            touchDidDrag = false
        }
    }

    override func touchesCancelled(with event: NSEvent) {
        guard isTouchBarSurface else {
            super.touchesCancelled(with: event)
            return
        }
        if activeTouchIdentity != nil {
            activeTouchIdentity = nil
            touchDidDrag = false
            simulation.handlePointerEnd()
        }
    }

    // MARK: - Preview Window Mouse Events

    override func mouseDown(with event: NSEvent) {
        guard !isTouchBarSurface else {
            super.mouseDown(with: event)
            return
        }
        mouseStartPoint = convert(event.locationInWindow, from: nil)
        mouseStartTime = ProcessInfo.processInfo.systemUptime
        mouseDidDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard !isTouchBarSurface else {
            super.mouseDragged(with: event)
            return
        }
        let pt = convert(event.locationInWindow, from: nil)
        let dist = abs(pt.x - mouseStartPoint.x)
        let held = ProcessInfo.processInfo.systemUptime - mouseStartTime
        if dist >= 6.0 || held >= 0.18 {
            mouseDidDrag = true
            simulation.handlePointerMove(to: stageX(fromViewX: pt.x))
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard !isTouchBarSurface else {
            super.mouseUp(with: event)
            return
        }
        let pt = convert(event.locationInWindow, from: nil)
        if mouseDidDrag {
            simulation.handlePointerEnd()
        } else {
            simulation.handleTap(at: stageX(fromViewX: pt.x))
        }
        mouseDidDrag = false
    }

    private func stageX(fromViewX vx: CGFloat) -> Double {
        guard bounds.width > 0 else { return Double(vx) }
        if isTouchBarSurface {
            return Double(vx)
        }
        return Double(vx / bounds.width) * simulation.stageWidth
    }
}
