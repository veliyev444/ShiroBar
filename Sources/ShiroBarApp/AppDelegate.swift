import AppKit
import Foundation
import ShiroCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum DefaultsKey {
        static let theme = "ShiroBar.theme"
        static let speed = "ShiroBar.speed"
        static let layoutMode = "ShiroBar.layoutMode"
        static let autoSleep = "ShiroBar.autoSleep"
        static let showsCloseBox = "ShiroBar.showsCloseBox"
        static let soundEnabled = "ShiroBar.soundEnabled"
        static let language = "ShiroBar.language"
    }

    private let simulation = ShiroSimulation(theme: .cozyRoom, stageWidth: 685.0)
    private lazy var touchBarController = TouchBarController(simulation: simulation)
    private lazy var previewController = PreviewWindowController(simulation: simulation)

    private var statusItem: NSStatusItem?
    private let statusMenu = NSMenu()
    private var frameTimer: Timer?
    private var lastFrameTimestamp: TimeInterval = 0
    private var statusSyncTick: Int = 0
    private var soundEnabled: Bool = false
    private var language: ShiroLanguage = ShiroLanguage.systemDefault

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        loadPreferences()
        previewController.language = language
        setupStatusItem()
        wireControllers()

        touchBarController.registerControlStripItem()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self else { return }
            self.touchBarController.present()
            self.updateTimerState()
        }

        updateTimerState()
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopTimer()
        touchBarController.teardown()
    }

    // MARK: - Persistence

    private func loadPreferences() {
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: DefaultsKey.language),
           let lang = ShiroLanguage(rawValue: raw) {
            language = lang
        }
        if let raw = defaults.string(forKey: DefaultsKey.theme),
           let theme = ShiroTheme(rawValue: raw) {
            simulation.theme = theme
        }
        if let raw = defaults.string(forKey: DefaultsKey.speed),
           let speed = ShiroSpeedPreset(rawValue: raw) {
            simulation.speedPreset = speed
        }
        if let raw = defaults.string(forKey: DefaultsKey.layoutMode),
           let mode = TouchBarLayoutMode(rawValue: raw) {
            touchBarController.layoutMode = mode
        }
        if defaults.object(forKey: DefaultsKey.autoSleep) != nil {
            simulation.autoSleepEnabled = defaults.bool(forKey: DefaultsKey.autoSleep)
        }
        if defaults.object(forKey: DefaultsKey.showsCloseBox) != nil {
            touchBarController.showsCloseButton = defaults.bool(forKey: DefaultsKey.showsCloseBox)
        }
        if defaults.object(forKey: DefaultsKey.soundEnabled) != nil {
            soundEnabled = defaults.bool(forKey: DefaultsKey.soundEnabled)
        }
    }

    private func savePreferences() {
        let defaults = UserDefaults.standard
        defaults.set(language.rawValue, forKey: DefaultsKey.language)
        defaults.set(simulation.theme.rawValue, forKey: DefaultsKey.theme)
        defaults.set(simulation.speedPreset.rawValue, forKey: DefaultsKey.speed)
        defaults.set(touchBarController.layoutMode.rawValue, forKey: DefaultsKey.layoutMode)
        defaults.set(simulation.autoSleepEnabled, forKey: DefaultsKey.autoSleep)
        defaults.set(touchBarController.showsCloseButton, forKey: DefaultsKey.showsCloseBox)
        defaults.set(soundEnabled, forKey: DefaultsKey.soundEnabled)
    }

    // MARK: - Controllers Wiring

    private func wireControllers() {
        simulation.onSoundCue = { [weak self] cue in
            guard let self, self.soundEnabled else { return }
            self.playSubtleCue(cue)
        }

        touchBarController.onPresentationStateChanged = { [weak self] _ in
            guard let self else { return }
            self.updateTimerState()
            self.syncPreviewControls()
        }

        previewController.onSelectTheme = { [weak self] theme in
            self?.selectTheme(theme)
        }
        previewController.onSelectSpeed = { [weak self] speed in
            self?.selectSpeed(speed)
        }
        previewController.onSelectLayout = { [weak self] layout in
            self?.selectLayoutMode(layout)
        }
        previewController.onSelectLanguage = { [weak self] lang in
            self?.selectLanguage(lang)
        }
        previewController.onToggleTouchBar = { [weak self] in
            self?.touchBarController.toggle()
        }
        previewController.onWindowVisibilityChanged = { [weak self] _ in
            self?.updateTimerState()
        }
    }

    private func playSubtleCue(_ cue: ShiroSoundCue) {
        let name: NSSound.Name
        switch cue {
        case .purrHappy: name = NSSound.Name("Pop")
        case .angryHmph: name = NSSound.Name("Funk")
        case .snackNom: name = NSSound.Name("Tink")
        case .softBoop: name = NSSound.Name("Morse")
        }
        if let sound = NSSound(named: name) {
            sound.volume = 0.22
            sound.play()
        }
    }

    // MARK: - Menu Bar Setup

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = ShiroArtRenderer.makeMiniShiroIcon(
            size: CGSize(width: 19, height: 19),
            includeCard: false
        )
        item.button?.imageScaling = .scaleProportionallyDown
        item.button?.toolTip = "ShiroBar"
        statusMenu.delegate = self
        item.menu = statusMenu
        self.statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu(menu)
    }

    private func rebuildMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        let isAz = (language == .az)
        let active = touchBarController.isTouchBarVisible || touchBarController.isSystemModalActive
        let mood = ShiroL10n.moodLabel(stats: simulation.stats, state: simulation.state, lang: language)

        let header = NSMenuItem(title: "Shiro · \(mood)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        menu.addItem(.separator())

        let toggleItem = NSMenuItem(
            title: active
                ? (isAz ? "Touch Bar-ı Gizlət" : "Hide Touch Bar")
                : (isAz ? "Touch Bar-da Göstər" : "Show on Touch Bar"),
            action: #selector(handleToggleTouchBar),
            keyEquivalent: "t"
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        let previewItem = NSMenuItem(
            title: isAz ? "Önizləmə və Ayarlar..." : "Preview & Settings...",
            action: #selector(handleOpenPreview),
            keyEquivalent: ","
        )
        previewItem.target = self
        menu.addItem(previewItem)

        menu.addItem(.separator())

        let snackItem = NSMenuItem(
            title: isAz ? "Şirniyyat at (Taiyaki / Dango / Süd)" : "Drop Snack (Taiyaki / Dango / Milk)",
            action: #selector(handleDropSnack),
            keyEquivalent: "f"
        )
        snackItem.target = self
        menu.addItem(snackItem)

        let ballItem = NSMenuItem(
            title: isAz ? "Yumaq at" : "Toss Yarn Ball",
            action: #selector(handleThrowBall),
            keyEquivalent: "b"
        )
        ballItem.target = self
        menu.addItem(ballItem)

        if simulation.theme.hasLoungeProp {
            let propName = ShiroL10n.loungePropName(simulation.theme, lang: language)
            let loungeItem = NSMenuItem(
                title: isAz ? "\(propName) — uzan" : "Lounge on \(propName)",
                action: #selector(handleLoungeSofa),
                keyEquivalent: "l"
            )
            loungeItem.target = self
            menu.addItem(loungeItem)

            let gameItem = NSMenuItem(
                title: isAz ? "Oyun oyna" : "Play Handheld Game",
                action: #selector(handleGameSofa),
                keyEquivalent: "g"
            )
            gameItem.target = self
            menu.addItem(gameItem)
        }

        let petItem = NSMenuItem(
            title: isAz ? "Başını sığalla" : "Headpat Shiro",
            action: #selector(handlePet),
            keyEquivalent: "p"
        )
        petItem.target = self
        menu.addItem(petItem)

        let isSleeping = (simulation.state == .sleeping || simulation.state == .sleepingOnSofa)
        let sleepTitle = isSleeping ? (isAz ? "Oyandır" : "Wake Up") : (isAz ? "Yatızdır" : "Sleep")
        let sleepItem = NSMenuItem(title: sleepTitle, action: #selector(handleToggleSleep), keyEquivalent: "z")
        sleepItem.target = self
        menu.addItem(sleepItem)

        menu.addItem(.separator())

        // Theme Submenu
        let themeMenu = NSMenu()
        for theme in ShiroTheme.allCases {
            let item = NSMenuItem(
                title: ShiroL10n.themeName(theme, lang: language),
                action: #selector(handlePickTheme(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = theme.rawValue
            item.state = (theme == simulation.theme) ? .on : .off
            themeMenu.addItem(item)
        }
        let themeRoot = NSMenuItem(title: isAz ? "Tema" : "Theme", action: nil, keyEquivalent: "")
        themeRoot.submenu = themeMenu
        menu.addItem(themeRoot)

        // Speed Submenu
        let speedMenu = NSMenu()
        for speed in ShiroSpeedPreset.allCases {
            let item = NSMenuItem(
                title: ShiroL10n.speedName(speed, lang: language),
                action: #selector(handlePickSpeed(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = speed.rawValue
            item.state = (speed == simulation.speedPreset) ? .on : .off
            speedMenu.addItem(item)
        }
        let speedRoot = NSMenuItem(title: isAz ? "Sürət" : "Speed", action: nil, keyEquivalent: "")
        speedRoot.submenu = speedMenu
        menu.addItem(speedRoot)

        // Settings Submenu (Layout, Close button, Auto-sleep, Sound, Language)
        let optMenu = NSMenu()
        for mode in TouchBarLayoutMode.allCases {
            let item = NSMenuItem(
                title: ShiroL10n.layoutName(mode, lang: language),
                action: #selector(handlePickLayout(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (mode == touchBarController.layoutMode) ? .on : .off
            optMenu.addItem(item)
        }
        optMenu.addItem(.separator())

        let closeBoxItem = NSMenuItem(
            title: isAz ? "Sol küncdə 'X' bağlama düyməsi" : "Show 'X' Close Button",
            action: #selector(handleToggleCloseBox),
            keyEquivalent: ""
        )
        closeBoxItem.target = self
        closeBoxItem.state = touchBarController.showsCloseButton ? .on : .off
        optMenu.addItem(closeBoxItem)

        let autoSleepItem = NSMenuItem(
            title: isAz ? "Sakit olanda avtomatik yatsın" : "Auto-sleep When Idle",
            action: #selector(handleToggleAutoSleep),
            keyEquivalent: ""
        )
        autoSleepItem.target = self
        autoSleepItem.state = simulation.autoSleepEnabled ? .on : .off
        optMenu.addItem(autoSleepItem)

        let soundItem = NSMenuItem(
            title: isAz ? "İncə səs effektləri" : "Subtle Sound Effects",
            action: #selector(handleToggleSound),
            keyEquivalent: ""
        )
        soundItem.target = self
        soundItem.state = soundEnabled ? .on : .off
        optMenu.addItem(soundItem)

        optMenu.addItem(.separator())

        for lang in ShiroLanguage.allCases {
            let langItem = NSMenuItem(
                title: lang.displayName,
                action: #selector(handlePickLanguage(_:)),
                keyEquivalent: ""
            )
            langItem.target = self
            langItem.representedObject = lang.rawValue
            langItem.state = (lang == language) ? .on : .off
            optMenu.addItem(langItem)
        }

        let optRoot = NSMenuItem(title: isAz ? "Ayarlar" : "Settings", action: nil, keyEquivalent: "")
        optRoot.submenu = optMenu
        menu.addItem(optRoot)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: isAz ? "Çıxış" : "Quit ShiroBar", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Animation Loop

    private func updateTimerState() {
        let shouldRun = touchBarController.isTouchBarVisible
            || touchBarController.isSystemModalActive
            || previewController.isWindowOpen

        if shouldRun {
            startTimerIfNeeded()
        } else {
            stopTimer()
        }
    }

    private func startTimerIfNeeded() {
        guard frameTimer == nil else { return }
        lastFrameTimestamp = ProcessInfo.processInfo.systemUptime
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stepFrame()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
    }

    private func stopTimer() {
        frameTimer?.invalidate()
        frameTimer = nil
    }

    private func stepFrame() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = now - lastFrameTimestamp
        lastFrameTimestamp = now

        simulation.tick(dt: dt)
        touchBarController.redrawIfNeeded()
        previewController.redrawIfVisible()

        statusSyncTick += 1
        if statusSyncTick >= 20 {
            statusSyncTick = 0
            syncPreviewControls()
        }
    }

    private func syncPreviewControls() {
        guard previewController.isWindowOpen else { return }
        let active = touchBarController.isTouchBarVisible || touchBarController.isSystemModalActive
        previewController.syncControls(touchBarActive: active, layoutMode: touchBarController.layoutMode)
    }

    // MARK: - Mutators

    private func selectTheme(_ theme: ShiroTheme) {
        simulation.theme = theme
        savePreferences()
        syncPreviewControls()
    }

    private func selectSpeed(_ speed: ShiroSpeedPreset) {
        simulation.speedPreset = speed
        savePreferences()
        syncPreviewControls()
    }

    private func selectLayoutMode(_ mode: TouchBarLayoutMode) {
        touchBarController.layoutMode = mode
        touchBarController.applyConfigurationChanges()
        savePreferences()
        syncPreviewControls()
    }

    private func selectLanguage(_ lang: ShiroLanguage) {
        language = lang
        previewController.language = lang
        savePreferences()
        syncPreviewControls()
    }

    // MARK: - Menu Actions

    @objc private func handleToggleTouchBar() {
        touchBarController.toggle()
        updateTimerState()
        syncPreviewControls()
    }

    @objc private func handleOpenPreview() {
        previewController.showAndFocus()
        syncPreviewControls()
        updateTimerState()
    }

    @objc private func handleDropSnack() { simulation.dropSnack() }
    @objc private func handleThrowBall() { simulation.throwYarnBall() }
    @objc private func handleLoungeSofa() { simulation.sendToSofa(activity: .lounge) }
    @objc private func handleGameSofa() { simulation.sendToSofa(activity: .game) }
    @objc private func handlePet() { simulation.petShiro() }
    @objc private func handleToggleSleep() {
        simulation.toggleSleep()
        syncPreviewControls()
    }

    @objc private func handlePickTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let theme = ShiroTheme(rawValue: raw) else { return }
        selectTheme(theme)
    }

    @objc private func handlePickSpeed(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let speed = ShiroSpeedPreset(rawValue: raw) else { return }
        selectSpeed(speed)
    }

    @objc private func handlePickLayout(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let mode = TouchBarLayoutMode(rawValue: raw) else { return }
        selectLayoutMode(mode)
    }

    @objc private func handlePickLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let lang = ShiroLanguage(rawValue: raw) else { return }
        selectLanguage(lang)
    }

    @objc private func handleToggleCloseBox() {
        touchBarController.showsCloseButton.toggle()
        touchBarController.applyConfigurationChanges()
        savePreferences()
    }

    @objc private func handleToggleAutoSleep() {
        simulation.autoSleepEnabled.toggle()
        savePreferences()
    }

    @objc private func handleToggleSound() {
        soundEnabled.toggle()
        savePreferences()
    }

    @objc private func handleQuit() {
        NSApp.terminate(nil)
    }
}
