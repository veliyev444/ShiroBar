import AppKit
import Foundation
import ShiroCore

@MainActor
final class PreviewWindowController: NSWindowController, NSWindowDelegate {
    let simulation: ShiroSimulation
    private let previewCanvas: ShiroCanvasView

    var language: ShiroLanguage = ShiroLanguage.systemDefault

    var onSelectTheme: ((ShiroTheme) -> Void)?
    var onSelectSpeed: ((ShiroSpeedPreset) -> Void)?
    var onSelectLayout: ((TouchBarLayoutMode) -> Void)?
    var onSelectLanguage: ((ShiroLanguage) -> Void)?
    var onToggleTouchBar: (() -> Void)?
    var onWindowVisibilityChanged: ((Bool) -> Void)?

    private let themePopup = NSPopUpButton()
    private let speedSegment = NSSegmentedControl()
    private let layoutSegment = NSSegmentedControl()
    private let languageSegment = NSSegmentedControl()
    private let toggleTouchBarButton = NSButton()
    private let snackButton = NSButton()
    private let ballButton = NSButton()
    private let sofaButton = NSButton()
    private let gameButton = NSButton()
    private let sleepButton = NSButton()
    private let tipLabel = NSTextField(labelWithString: "")
    private let themeLabel = NSTextField(labelWithString: "")
    private let speedLabel = NSTextField(labelWithString: "")
    private let barLabel = NSTextField(labelWithString: "")
    private let moodBadge = NSTextField(labelWithString: "")
    private let statsLabel = NSTextField(labelWithString: "")

    var isWindowOpen: Bool {
        window?.isVisible ?? false
    }

    init(simulation: ShiroSimulation) {
        self.simulation = simulation
        self.previewCanvas = ShiroCanvasView(
            simulation: simulation,
            isTouchBarSurface: false,
            preferredWidth: 685.0
        )

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 270),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        panel.title = "ShiroBar"
        panel.isFloatingPanel = false
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.backgroundColor = NSColor(calibratedRed: 0.08, green: 0.08, blue: 0.12, alpha: 1.0)
        panel.isReleasedWhenClosed = false
        panel.center()

        super.init(window: panel)
        panel.delegate = self

        buildUI(in: panel)
        syncControls(touchBarActive: false, layoutMode: .withControlStrip)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    private func buildUI(in window: NSWindow) {
        guard let contentView = window.contentView else { return }

        let rootStack = NSStackView()
        rootStack.orientation = .vertical
        rootStack.alignment = .leading
        rootStack.spacing = 12
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 15),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            rootStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -14)
        ])

        // Header Row with Shiro Logo + Title + Mood + Language Switch + Touch Bar Toggle
        let headerRow = NSStackView()
        headerRow.orientation = .horizontal
        headerRow.alignment = .centerY
        headerRow.spacing = 10
        headerRow.translatesAutoresizingMaskIntoConstraints = false

        let logoView = NSImageView(image: ShiroArtRenderer.makeMiniShiroIcon(size: CGSize(width: 30, height: 30), includeCard: true))
        logoView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            logoView.widthAnchor.constraint(equalToConstant: 30),
            logoView.heightAnchor.constraint(equalToConstant: 30)
        ])

        let titleStack = NSStackView()
        titleStack.orientation = .vertical
        titleStack.alignment = .leading
        titleStack.spacing = 1

        let titleLabel = NSTextField(labelWithString: "ShiroBar")
        titleLabel.font = NSFont.systemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = NSColor(white: 0.96, alpha: 1.0)

        moodBadge.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        moodBadge.textColor = NSColor(calibratedRed: 0.98, green: 0.72, blue: 0.84, alpha: 0.95)

        titleStack.addArrangedSubview(titleLabel)
        titleStack.addArrangedSubview(moodBadge)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        languageSegment.segmentCount = 2
        languageSegment.setLabel("EN", forSegment: 0)
        languageSegment.setLabel("AZ", forSegment: 1)
        languageSegment.target = self
        languageSegment.action = #selector(handleLanguageChange)

        toggleTouchBarButton.bezelStyle = .rounded
        toggleTouchBarButton.target = self
        toggleTouchBarButton.action = #selector(handleToggleTouchBar)

        headerRow.addArrangedSubview(logoView)
        headerRow.addArrangedSubview(titleStack)
        headerRow.addArrangedSubview(spacer)
        headerRow.addArrangedSubview(languageSegment)
        headerRow.addArrangedSubview(toggleTouchBarButton)
        rootStack.addArrangedSubview(headerRow)
        headerRow.widthAnchor.constraint(equalTo: rootStack.widthAnchor).isActive = true

        // Glossy OLED MacBook Touch Bar Bezel Container
        let bezel = NSView()
        bezel.wantsLayer = true
        bezel.layer?.backgroundColor = NSColor.black.cgColor
        bezel.layer?.cornerRadius = 9
        bezel.layer?.borderWidth = 1.4
        bezel.layer?.borderColor = NSColor(calibratedRed: 0.28, green: 0.26, blue: 0.36, alpha: 0.9).cgColor
        bezel.translatesAutoresizingMaskIntoConstraints = false

        previewCanvas.translatesAutoresizingMaskIntoConstraints = false
        previewCanvas.wantsLayer = true
        previewCanvas.layer?.cornerRadius = 5
        previewCanvas.layer?.masksToBounds = true
        bezel.addSubview(previewCanvas)

        NSLayoutConstraint.activate([
            bezel.heightAnchor.constraint(equalToConstant: 44),
            previewCanvas.leadingAnchor.constraint(equalTo: bezel.leadingAnchor, constant: 10),
            previewCanvas.trailingAnchor.constraint(equalTo: bezel.trailingAnchor, constant: -10),
            previewCanvas.centerYAnchor.constraint(equalTo: bezel.centerYAnchor),
            previewCanvas.heightAnchor.constraint(equalToConstant: 30)
        ])

        rootStack.addArrangedSubview(bezel)
        bezel.widthAnchor.constraint(equalTo: rootStack.widthAnchor).isActive = true

        // Gesture Hint
        tipLabel.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        tipLabel.textColor = NSColor(white: 0.60, alpha: 1.0)
        rootStack.addArrangedSubview(tipLabel)

        // Play & Interaction Buttons
        let actionRow = NSStackView()
        actionRow.orientation = .horizontal
        actionRow.spacing = 8

        snackButton.bezelStyle = .rounded
        snackButton.target = self
        snackButton.action = #selector(handleDropSnack)

        ballButton.bezelStyle = .rounded
        ballButton.target = self
        ballButton.action = #selector(handleThrowBall)

        sofaButton.bezelStyle = .rounded
        sofaButton.target = self
        sofaButton.action = #selector(handleLoungeSofa)

        gameButton.bezelStyle = .rounded
        gameButton.target = self
        gameButton.action = #selector(handleGameSofa)

        sleepButton.bezelStyle = .rounded
        sleepButton.target = self
        sleepButton.action = #selector(handleToggleSleep)

        actionRow.addArrangedSubview(snackButton)
        actionRow.addArrangedSubview(ballButton)
        actionRow.addArrangedSubview(sofaButton)
        actionRow.addArrangedSubview(gameButton)
        actionRow.addArrangedSubview(sleepButton)
        rootStack.addArrangedSubview(actionRow)

        // Compact Settings Row
        let settingsRow = NSStackView()
        settingsRow.orientation = .horizontal
        settingsRow.alignment = .centerY
        settingsRow.spacing = 12

        styleFieldLabel(themeLabel)
        styleFieldLabel(speedLabel)
        styleFieldLabel(barLabel)

        themePopup.target = self
        themePopup.action = #selector(handleThemeChange)

        speedSegment.segmentCount = ShiroSpeedPreset.allCases.count
        speedSegment.target = self
        speedSegment.action = #selector(handleSpeedChange)

        layoutSegment.segmentCount = 2
        layoutSegment.target = self
        layoutSegment.action = #selector(handleLayoutChange)

        settingsRow.addArrangedSubview(themeLabel)
        settingsRow.addArrangedSubview(themePopup)
        settingsRow.addArrangedSubview(speedLabel)
        settingsRow.addArrangedSubview(speedSegment)
        settingsRow.addArrangedSubview(barLabel)
        settingsRow.addArrangedSubview(layoutSegment)
        rootStack.addArrangedSubview(settingsRow)

        // Footer Stats
        statsLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        statsLabel.textColor = NSColor(white: 0.56, alpha: 1.0)
        rootStack.addArrangedSubview(statsLabel)
    }

    private func styleFieldLabel(_ lbl: NSTextField) {
        lbl.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        lbl.textColor = NSColor(white: 0.78, alpha: 1.0)
    }

    func showAndFocus() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        onWindowVisibilityChanged?(true)
    }

    func syncControls(touchBarActive: Bool, layoutMode: TouchBarLayoutMode) {
        let isAz = (language == .az)
        languageSegment.selectedSegment = isAz ? 1 : 0

        themePopup.removeAllItems()
        for t in ShiroTheme.allCases {
            themePopup.addItem(withTitle: ShiroL10n.themeName(t, lang: language))
        }
        if let idx = ShiroTheme.allCases.firstIndex(of: simulation.theme) {
            themePopup.selectItem(at: idx)
        }

        for (idx, preset) in ShiroSpeedPreset.allCases.enumerated() {
            speedSegment.setLabel(ShiroL10n.speedName(preset, lang: language), forSegment: idx)
        }
        if let idx = ShiroSpeedPreset.allCases.firstIndex(of: simulation.speedPreset) {
            speedSegment.selectedSegment = idx
        }

        layoutSegment.setLabel(isAz ? "Control Strip" : "Control Strip", forSegment: 0)
        layoutSegment.setLabel(isAz ? "Tam Genişlik" : "Full Width", forSegment: 1)
        layoutSegment.selectedSegment = (layoutMode == .withControlStrip) ? 0 : 1

        themeLabel.stringValue = isAz ? "Tema:" : "Theme:"
        speedLabel.stringValue = isAz ? "Sürət:" : "Speed:"
        barLabel.stringValue = "Bar:"

        tipLabel.stringValue = isAz
            ? "Toxun = sığalla · Çox dürt = əsəbləşsin 💢 · Divana toxun = uzansın · Boş yer = şirniyyat · Sürüşdür = izləsin"
            : "Tap = pet · Poke 3x = angry 💢 · Tap sofa = lounge · Tap floor = snack · Drag finger = chase"

        snackButton.title = isAz ? "Şirniyyat at" : "Drop Snack"
        ballButton.title = isAz ? "Yumaq at" : "Toss Yarn"
        sofaButton.title = isAz ? "Divanda uzan" : "Lounge"
        sofaButton.isEnabled = simulation.theme.hasLoungeProp
        gameButton.title = isAz ? "Oyun oyna" : "Play Game"
        gameButton.isEnabled = simulation.theme.hasLoungeProp

        let isSleeping = (simulation.state == .sleeping || simulation.state == .sleepingOnSofa)
        sleepButton.title = isSleeping ? (isAz ? "Oyandır" : "Wake Up") : (isAz ? "Yatızdır" : "Sleep")
        toggleTouchBarButton.title = touchBarActive
            ? (isAz ? "Touch Bar-ı Gizlət" : "Hide Touch Bar")
            : (isAz ? "Touch Bar-da Göstər" : "Show on Touch Bar")

        let moodText = ShiroL10n.moodLabel(stats: simulation.stats, state: simulation.state, lang: language)
        moodBadge.stringValue = "Shiro · \(moodText)"

        let tbStatus = touchBarActive ? (isAz ? "Aktiv" : "Active") : (isAz ? "Gizli" : "Hidden")
        if isAz {
            statsLabel.stringValue = "Touch Bar: \(tbStatus)  ·  Sığal: \(simulation.stats.petsCount)  ·  Şirniyyat: \(simulation.stats.snacksEaten)  ·  Əsəb: \(simulation.stats.angerCount)"
        } else {
            statsLabel.stringValue = "Touch Bar: \(tbStatus)  ·  Pets: \(simulation.stats.petsCount)  ·  Snacks: \(simulation.stats.snacksEaten)  ·  Grumpy: \(simulation.stats.angerCount)"
        }
    }

    func redrawIfVisible() {
        if isWindowOpen {
            previewCanvas.needsDisplay = true
        }
    }

    func windowWillClose(_ notification: Notification) {
        onWindowVisibilityChanged?(false)
    }

    // MARK: - Actions

    @objc private func handleToggleTouchBar() { onToggleTouchBar?() }
    @objc private func handleDropSnack() { simulation.dropSnack() }
    @objc private func handleThrowBall() { simulation.throwYarnBall() }
    @objc private func handleLoungeSofa() { simulation.sendToSofa(activity: .lounge) }
    @objc private func handleGameSofa() { simulation.sendToSofa(activity: .game) }
    @objc private func handleToggleSleep() { simulation.toggleSleep() }

    @objc private func handleThemeChange() {
        let idx = themePopup.indexOfSelectedItem
        guard idx >= 0, idx < ShiroTheme.allCases.count else { return }
        onSelectTheme?(ShiroTheme.allCases[idx])
    }

    @objc private func handleSpeedChange() {
        let idx = speedSegment.selectedSegment
        guard idx >= 0, idx < ShiroSpeedPreset.allCases.count else { return }
        onSelectSpeed?(ShiroSpeedPreset.allCases[idx])
    }

    @objc private func handleLayoutChange() {
        let mode: TouchBarLayoutMode = (layoutSegment.selectedSegment == 1) ? .fullWidth : .withControlStrip
        onSelectLayout?(mode)
    }

    @objc private func handleLanguageChange() {
        let lang: ShiroLanguage = (languageSegment.selectedSegment == 1) ? .az : .en
        onSelectLanguage?(lang)
    }
}
