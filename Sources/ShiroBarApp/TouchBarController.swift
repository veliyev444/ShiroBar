import AppKit
import Foundation
import ShiroCore

@MainActor
final class TouchBarController: NSObject, NSTouchBarDelegate {
    private static let trayIdentifier = NSTouchBarItem.Identifier("com.local.ShiroBar.tray")
    private static let canvasIdentifier = NSTouchBarItem.Identifier("com.local.ShiroBar.canvas")

    let simulation: ShiroSimulation
    var layoutMode: TouchBarLayoutMode = .withControlStrip
    var showsCloseButton: Bool = true
    var onPresentationStateChanged: ((Bool) -> Void)?

    private(set) var isTouchBarVisible: Bool = false
    private(set) var isSystemModalActive: Bool = false

    private let bridge = DFRBridge.shared
    private let shiroTouchBar: NSTouchBar
    private let canvasView: ShiroCanvasView
    private let canvasItem: NSCustomTouchBarItem
    private let trayItem: NSCustomTouchBarItem
    private let trayButton: NSButton
    private var isTrayRegistered: Bool = false

    init(simulation: ShiroSimulation) {
        self.simulation = simulation

        let screenWidth = bridge.touchBarScreenSize.width
        self.canvasView = ShiroCanvasView(
            simulation: simulation,
            isTouchBarSurface: true,
            preferredWidth: max(685.0, screenWidth)
        )

        self.canvasItem = NSCustomTouchBarItem(identifier: Self.canvasIdentifier)
        self.canvasItem.view = canvasView
        self.canvasView.heightAnchor.constraint(equalToConstant: 30.0).isActive = true

        self.trayButton = NSButton(title: "", target: nil, action: nil)
        self.trayButton.translatesAutoresizingMaskIntoConstraints = false
        self.trayButton.isBordered = false
        self.trayButton.imageScaling = .scaleProportionallyDown
        self.trayButton.imagePosition = .imageOnly
        self.trayButton.image = ShiroArtRenderer.makeMiniShiroIcon(
            size: CGSize(width: 24, height: 24),
            includeCard: false
        )
        NSLayoutConstraint.activate([
            self.trayButton.widthAnchor.constraint(equalToConstant: 36.0),
            self.trayButton.heightAnchor.constraint(equalToConstant: 30.0)
        ])

        self.trayItem = NSCustomTouchBarItem(identifier: Self.trayIdentifier)
        self.trayItem.view = trayButton

        self.shiroTouchBar = NSTouchBar()

        super.init()

        self.trayButton.target = self
        self.trayButton.action = #selector(handleTrayTap)

        self.shiroTouchBar.delegate = self
        self.shiroTouchBar.defaultItemIdentifiers = [Self.canvasIdentifier]
        self.shiroTouchBar.principalItemIdentifier = Self.canvasIdentifier

        self.canvasView.onVisibilityChange = { [weak self] visible in
            guard let self else { return }
            self.isTouchBarVisible = visible
            if !visible {
                self.isSystemModalActive = false
            }
            self.onPresentationStateChanged?(visible)
        }
    }

    func registerControlStripItem() {
        guard bridge.supportsSystemModalTouchBar, !isTrayRegistered else { return }
        bridge.addSystemTrayItem(trayItem)
        bridge.setControlStripPresence(true, for: Self.trayIdentifier)
        isTrayRegistered = true
    }

    func present() {
        guard bridge.supportsSystemModalTouchBar else { return }
        if !isTrayRegistered {
            registerControlStripItem()
        }
        bridge.setShowsCloseBoxWhenFrontMost(showsCloseButton)
        bridge.presentSystemModalTouchBar(
            shiroTouchBar,
            placement: layoutMode.placementValue,
            systemTrayItemIdentifier: Self.trayIdentifier
        )
        isSystemModalActive = true
        onPresentationStateChanged?(true)
    }

    func dismiss() {
        guard bridge.supportsSystemModalTouchBar else { return }
        bridge.dismissSystemModalTouchBar(shiroTouchBar)
        isSystemModalActive = false
        isTouchBarVisible = false
        onPresentationStateChanged?(false)
    }

    func toggle() {
        if isTouchBarVisible || isSystemModalActive {
            dismiss()
        } else {
            present()
        }
    }

    func applyConfigurationChanges() {
        if isTouchBarVisible || isSystemModalActive {
            bridge.dismissSystemModalTouchBar(shiroTouchBar)
            bridge.setShowsCloseBoxWhenFrontMost(showsCloseButton)
            bridge.presentSystemModalTouchBar(
                shiroTouchBar,
                placement: layoutMode.placementValue,
                systemTrayItemIdentifier: Self.trayIdentifier
            )
            isSystemModalActive = true
        }
    }

    func redrawIfNeeded() {
        if isTouchBarVisible || isSystemModalActive {
            canvasView.needsDisplay = true
        }
    }

    func teardown() {
        if bridge.supportsSystemModalTouchBar {
            bridge.dismissSystemModalTouchBar(shiroTouchBar)
            if isTrayRegistered {
                bridge.setControlStripPresence(false, for: Self.trayIdentifier)
                bridge.removeSystemTrayItem(trayItem)
                isTrayRegistered = false
            }
        }
        isSystemModalActive = false
        isTouchBarVisible = false
    }

    @objc private func handleTrayTap() {
        toggle()
    }

    // MARK: - NSTouchBarDelegate

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        if identifier == Self.canvasIdentifier {
            return canvasItem
        }
        return nil
    }
}
