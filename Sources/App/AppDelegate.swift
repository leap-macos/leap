import Cocoa
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var signalSources: [DispatchSourceSignal] = []
    private let state = AppState.shared

    func applicationDidFinishLaunching(_ notification: Notification) {
        EmptySpaceGuard.install()
        AppSpaceJump.install()
        Watchdog.start()
        installSignalHandlers()
        observeChanges()
        updateStatusItem()
        Updates.shared.start()
        NSApp.mainMenu = makeMainMenu()

        if AXIsProcessTrusted() {
            Engine.update()
            if CommandLine.arguments.contains("--show-settings") { showSettings() }
        } else {
            log("Accessibility permission missing; showing onboarding")
            removeStaleAccessibilityEntry()
            showOnboarding()
            waitForAccessibility()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if AXIsProcessTrusted() { showSettings() } else { showOnboarding() }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        Engine.stop()
    }

    private func observeChanges() {
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Engine.update()
            self?.updateStatusItem()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.state.refresh()
            self?.updateStatusItem()
        }
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard EmptySpaceGuard.appHasVisibleWindows() else { return }
            self?.state.refresh()
        }
    }

    private func installSignalHandlers() {
        for signalNumber in [SIGTERM, SIGINT, SIGHUP] {
            signal(signalNumber, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: signalNumber, queue: .main)
            source.setEventHandler {
                Engine.stop()
                exit(0)
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private func waitForAccessibility() {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard AXIsProcessTrusted() else { return }
            timer.invalidate()
            log("Accessibility permission granted; relaunching")
            self?.relaunch()
        }
    }

    private func removeStaleAccessibilityEntry() {
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else { return }
        let reset = Process()
        reset.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        reset.arguments = ["reset", "Accessibility", bundleIdentifier]
        reset.standardOutput = FileHandle.nullDevice
        reset.standardError = FileHandle.nullDevice
        do {
            try reset.run()
            reset.waitUntilExit()
        } catch {
            log("could not reset the Accessibility entry: \(error.localizedDescription)")
        }
    }

    private func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.arguments = ["--show-settings"]
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, error in
            if let error { log("could not relaunch: \(error.localizedDescription)") }
            DispatchQueue.main.async { exit(0) }
        }
    }

    private func updateStatusItem() {
        guard Preferences.showMenuBarIcon else {
            if let item = statusItem { NSStatusBar.system.removeStatusItem(item) }
            statusItem = nil
            return
        }
        let item = statusItem ?? makeStatusItem()
        guard let button = item.button else { return }
        button.image = statusImage
        button.imagePosition = .imageLeading
        button.title = statusTitle
        button.toolTip = statusText
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
        return item
    }

    private var statusText: String {
        if !AXIsProcessTrusted() { return "Leap needs Accessibility permission" }
        return Preferences.enabled ? "Leap is on" : "Leap is paused"
    }

    private var statusImage: NSImage? {
        if !AXIsProcessTrusted() {
            return NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: statusText)
        }
        return SpringIcon.image(dimmed: !Preferences.enabled, description: statusText)
    }

    private var statusTitle: String {
        guard Preferences.showSpaceNumber, let layout = SystemSpaces.currentLayout() else { return "" }
        return " \(layout.activeIndex + 1)"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(label(statusText))
        let space = currentSpaceText()
        if !space.isEmpty { menu.addItem(label(space)) }
        menu.addItem(.separator())
        if AXIsProcessTrusted() {
            menu.addItem(action(Preferences.enabled ? "Pause Leap" : "Resume Leap", #selector(togglePaused)))
        } else {
            menu.addItem(action("Allow Accessibility…", #selector(showOnboardingFromMenu)))
        }
        menu.addItem(action("Settings…", #selector(showSettingsFromMenu), key: ","))
        if Updates.shared.isAvailable {
            menu.addItem(action("Check for Updates…", #selector(checkForUpdates)))
        }
        menu.addItem(.separator())
        menu.addItem(action("Quit Leap", #selector(quit), key: "q"))
    }

    private func makeMainMenu() -> NSMenu {
        let appMenu = submenu("Leap", [
            action("Settings…", #selector(showSettingsFromMenu), key: ","),
            .separator(),
            action("Quit Leap", #selector(quit), key: "q"),
        ])
        let editMenu = submenu("Edit", [
            standard("Undo", Selector(("undo:")), key: "z"),
            standard("Redo", Selector(("redo:")), key: "Z"),
            .separator(),
            standard("Cut", #selector(NSText.cut(_:)), key: "x"),
            standard("Copy", #selector(NSText.copy(_:)), key: "c"),
            standard("Paste", #selector(NSText.paste(_:)), key: "v"),
            standard("Select All", #selector(NSText.selectAll(_:)), key: "a"),
        ])
        let windowMenu = submenu("Window", [
            standard("Close", #selector(NSWindow.performClose(_:)), key: "w"),
            standard("Minimize", #selector(NSWindow.performMiniaturize(_:)), key: "m"),
        ])
        let menu = NSMenu()
        [appMenu, editMenu, windowMenu].forEach(menu.addItem)
        return menu
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        item.submenu = menu
        return item
    }

    private func standard(_ title: String, _ selector: Selector, key: String) -> NSMenuItem {
        NSMenuItem(title: title, action: selector, keyEquivalent: key)
    }

    private func label(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func togglePaused() {
        Preferences.enabled.toggle()
    }

    @objc private func showSettingsFromMenu() {
        showSettings()
    }

    @objc private func showOnboardingFromMenu() {
        showOnboarding()
    }

    @objc private func checkForUpdates() {
        Updates.shared.checkForUpdates()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showSettings() {
        let window = settingsWindow ?? makeSettingsWindow()
        settingsWindow = window
        present(window)
    }

    private func showOnboarding() {
        let window = onboardingWindow ?? makeWindow(
            NSHostingController(rootView: OnboardingView()), title: "Welcome to Leap")
        onboardingWindow = window
        present(window)
    }

    private func present(_ window: NSWindow) {
        state.refresh()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeSettingsWindow() -> NSWindow {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        tabs.addTabViewItem(tab("General", "gearshape", GeneralSettingsView()))
        tabs.addTabViewItem(tab("Switching", "arrow.left.arrow.right", SwitchingSettingsView()))
        tabs.addTabViewItem(tab("Permissions", "lock.shield", PermissionsSettingsView()))
        tabs.addTabViewItem(tab("About", "info.circle", AboutView()))
        return makeWindow(tabs, title: "Leap Settings")
    }

    private func tab<Content: View>(_ label: String, _ symbol: String, _ view: Content) -> NSTabViewItem {
        let controller = NSHostingController(rootView: view.tint(.leapBlue))
        controller.sizingOptions = .preferredContentSize
        controller.title = label
        let item = NSTabViewItem(viewController: controller)
        item.label = label
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        return item
    }

    private func makeWindow(_ controller: NSViewController, title: String) -> NSWindow {
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.title = title
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
