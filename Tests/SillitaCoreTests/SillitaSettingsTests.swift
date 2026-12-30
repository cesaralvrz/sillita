import Foundation
import Observation
import os
import Testing
@testable import SillitaCore

@MainActor
@Suite struct SillitaSettingsTests {
    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        // An absolute path keeps the plist out of ~/Library/Preferences.
        let box = try Sandbox()
        let suite = box.root.appending(path: "defaults").path
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults)
    }

    @Test func defaultValues() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            #expect(settings.appLanguage == .system)
            #expect(settings.resolvedLanguage == .resolve(preference: .system))
            #expect(settings.appearance == .system)
            #expect(settings.captureMode == .manual)
            #expect(settings.chairPositionX == nil)
            #expect(settings.chairPositionY == nil)
            #expect(settings.chairSkin == .classic)
            #expect(settings.chairSize == .medium)
            #expect(settings.windowLevel == .desktop)
            #expect(!settings.launchAtLogin)
            #expect(settings.organizationDestinationPath == "~/Documents/Sillita")
            #expect(!settings.claudeEnabled)
            #expect(settings.claudeBackend == .cli)
            #expect(settings.claudeModel == "claude-sonnet-5-5")
            #expect(settings.showMenuBarIcon)
            #expect(settings.soundEffectsEnabled)
        }
    }

    @Test func persistsEveryValue() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            settings.appLanguage = .spanish
            settings.appearance = .dark
            settings.captureMode = .autoDesktop
            settings.chairPositionX = 0
            settings.chairPositionY = -42.5
            settings.chairSkin = .clay
            settings.chairSize = .large
            settings.windowLevel = .floating
            settings.launchAtLogin = true
            settings.organizationDestinationPath = "/tmp/Destino"
            settings.claudeEnabled = true
            settings.claudeBackend = .api
            settings.claudeModel = "otro-modelo"
            settings.showMenuBarIcon = false
            settings.soundEffectsEnabled = false

            let reloaded = SillitaSettings(defaults: defaults)
            #expect(reloaded.appLanguage == .spanish)
            #expect(reloaded.resolvedLanguage == .spanish)
            #expect(reloaded.appearance == .dark)
            #expect(reloaded.captureMode == .autoDesktop)
            #expect(reloaded.chairPositionX == 0)
            #expect(reloaded.chairPositionY == -42.5)
            #expect(reloaded.chairSkin == .clay)
            #expect(defaults.string(forKey: "chairSkin") == "clay")
            #expect(reloaded.chairSize == .large)
            #expect(reloaded.windowLevel == .floating)
            #expect(reloaded.launchAtLogin)
            #expect(reloaded.organizationDestinationPath == "/tmp/Destino")
            #expect(reloaded.claudeEnabled)
            #expect(reloaded.claudeBackend == .api)
            #expect(reloaded.claudeModel == "otro-modelo")
            #expect(!reloaded.showMenuBarIcon)
            #expect(!reloaded.soundEffectsEnabled)

            reloaded.chairPositionX = nil
            #expect(SillitaSettings(defaults: defaults).chairPositionX == nil)
        }
    }

    @Test func languageChangesAreObservable() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            settings.appLanguage = .english
            let changed = OSAllocatedUnfairLock(initialState: false)
            let before = withObservationTracking { settings.resolvedLanguage } onChange: {
                changed.withLock { $0 = true }
            }
            settings.appLanguage = .spanish
            #expect(before == .english)
            #expect(changed.withLock { $0 })
            #expect(settings.resolvedLanguage == .spanish)
        }
    }

    @Test func appearanceChangesAreObservable() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            let changed = OSAllocatedUnfairLock(initialState: false)
            let before = withObservationTracking { settings.appearance } onChange: {
                changed.withLock { $0 = true }
            }
            settings.appearance = .light
            #expect(before == .system)
            #expect(changed.withLock { $0 })
            #expect(SillitaSettings(defaults: defaults).appearance == .light)
        }
    }

    @Test func chairSkinChangesAreObservable() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            let changed = OSAllocatedUnfairLock(initialState: false)
            let before = withObservationTracking { settings.chairSkin } onChange: {
                changed.withLock { $0 = true }
            }
            settings.chairSkin = .pixel
            #expect(before == .classic)
            #expect(changed.withLock { $0 })
            #expect(settings.chairSkin == .pixel)
        }
    }

    @Test func invalidStoredValueFallsBack() throws {
        try withDefaults { defaults in
            defaults.set("marble", forKey: "chairSkin")
            #expect(SillitaSettings(defaults: defaults).chairSkin == .classic)
            defaults.set("gigante", forKey: "chairSize")
            #expect(SillitaSettings(defaults: defaults).chairSize == .medium)
            defaults.set("sepia", forKey: "appearance")
            #expect(SillitaSettings(defaults: defaults).appearance == .system)
        }
    }

    @Test func destinationURL() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            let expected = NSHomeDirectory() + "/Documents/Sillita"
            #expect(settings.organizationDestinationURL.path == expected)
            settings.organizationDestinationPath = "  "
            #expect(settings.organizationDestinationURL.path == expected)
            settings.organizationDestinationPath = "/tmp/Destino"
            #expect(settings.organizationDestinationURL.path == "/tmp/Destino")
        }
    }

    @Test func chairDimensions() {
        #expect(ChairSize.allCases.map(\.dimension) == [110, 145, 185])
    }
}
