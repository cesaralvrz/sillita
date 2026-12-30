import Foundation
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
            #expect(settings.captureMode == .manual)
            #expect(settings.chairPositionX == nil)
            #expect(settings.chairPositionY == nil)
            #expect(settings.chairSize == .medium)
            #expect(settings.windowLevel == .desktop)
            #expect(!settings.launchAtLogin)
            #expect(settings.organizationDestinationPath == "~/Documents/Sillita")
            #expect(!settings.claudeEnabled)
            #expect(settings.claudeBackend == .cli)
            #expect(settings.claudeModel == "claude-sonnet-4-20250514")
            #expect(settings.showMenuBarIcon)
            #expect(settings.soundEffectsEnabled)
        }
    }

    @Test func persistsEveryValue() throws {
        try withDefaults { defaults in
            let settings = SillitaSettings(defaults: defaults)
            settings.captureMode = .autoDesktop
            settings.chairPositionX = 0
            settings.chairPositionY = -42.5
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
            #expect(reloaded.captureMode == .autoDesktop)
            #expect(reloaded.chairPositionX == 0)
            #expect(reloaded.chairPositionY == -42.5)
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

    @Test func invalidStoredValueFallsBack() throws {
        try withDefaults { defaults in
            defaults.set("gigante", forKey: "chairSize")
            #expect(SillitaSettings(defaults: defaults).chairSize == .medium)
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
