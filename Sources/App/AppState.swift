import Cocoa
import ServiceManagement

final class AppState: ObservableObject {
    static let shared = AppState()

    @Published private(set) var isTrusted = AXIsProcessTrusted()
    @Published private(set) var spaceText = ""
    @Published private(set) var loginItemStatus = SMAppService.mainApp.status
    @Published private(set) var shortcutUnavailable = false
    @Published private(set) var systemSwitchesOnActivation = AppSpaceJump.systemSwitchesOnActivation

    var openAtLogin: Bool { loginItemStatus == .enabled }

    func refresh() {
        isTrusted = AXIsProcessTrusted()
        spaceText = currentSpaceText()
        loginItemStatus = SMAppService.mainApp.status
        shortcutUnavailable = HotKeys.registrationFailed
        systemSwitchesOnActivation = AppSpaceJump.systemSwitchesOnActivation
    }

    func setOpenAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            log("could not change Open at Login: \(error.localizedDescription)")
        }
        refresh()
    }

    func requestAccessibility() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary)
    }

    func openAccessibilitySettings() {
        let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }

    func openDesktopSettings() {
        let pane = "x-apple.systempreferences:com.apple.Desktop-Settings.extension"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}

func currentSpaceText() -> String {
    SystemSpaces.currentLayout()?.position ?? ""
}
