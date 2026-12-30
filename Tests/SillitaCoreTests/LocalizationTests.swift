import Foundation
import Testing
@testable import SillitaCore

@Suite struct ResolvedLanguageTests {
    @Test(arguments: [
        (["es-ES", "en-US"], ResolvedLanguage.spanish),
        (["en-GB", "es-ES"], .english),
        (["fr-FR", "de-DE"], .english),
        (["fr-FR", "es-MX"], .spanish),
        (["fr-FR", "en", "es"], .english),
        (["es-419"], .spanish), (["es"], .spanish), (["es_MX"], .spanish), (["ES-es"], .spanish),
        (["est-EE", "es"], .spanish),
        (["est-EE", "fr"], .english),  // Not Spanish, despite the prefix.
        (["enm", "es"], .spanish),  // Not English either.
        ([], .english),
    ])
    func followsSystemOrder(preferred: [String], expected: ResolvedLanguage) {
        #expect(ResolvedLanguage.resolve(preference: .system, preferredLanguages: preferred) == expected)
    }

    @Test(arguments: [["es-ES"], ["en-US"], ["fr-FR"], []])
    func explicitPreferenceWins(preferred: [String]) {
        #expect(ResolvedLanguage.resolve(preference: .english, preferredLanguages: preferred) == .english)
        #expect(ResolvedLanguage.resolve(preference: .spanish, preferredLanguages: preferred) == .spanish)
    }
}

@Suite struct LocalizedTextTests {
    @Test func stageSubtitles() {
        #expect(ChairStage.allCases.map { $0.statusSubtitle(for: .english) } == [
            "Your desktop is clean", "Just a couple of things here",
            "Keep piling it on?", "This chair can't take any more!",
        ])
        #expect(ChairStage.allCases.map { $0.statusSubtitle(for: .spanish) } == [
            "Tu escritorio está limpio", "Un par de cosas por aquí",
            "¿Seguimos acumulando?", "¡Esta silla ya no puede más!",
        ])
    }

    @Test func settingNames() {
        func names<T: CaseIterable & LocalizedNaming>(_: T.Type, _ language: ResolvedLanguage) -> [String] {
            T.allCases.map { $0.displayName(for: language) }
        }
        #expect(names(AppLanguagePreference.self, .english) == ["System", "English", "Español"])
        #expect(names(AppLanguagePreference.self, .spanish) == ["Sistema", "English", "Español"])
        #expect(names(AppAppearancePreference.self, .english) == ["System", "Light", "Dark"])
        #expect(names(AppAppearancePreference.self, .spanish) == ["Sistema", "Claro", "Oscuro"])
        #expect(names(ChairSkin.self, .english) == ["Wood", "Pixel", "Clay"])
        #expect(names(ChairSkin.self, .spanish) == ["Madera", "Pixel", "Arcilla"])
        #expect(names(ChairSize.self, .english) == ["Small", "Medium", "Large"])
        #expect(names(ChairSize.self, .spanish) == ["Pequeña", "Mediana", "Grande"])
        #expect(names(WindowLevelPreference.self, .english) == ["On the desktop", "Always visible"])
        #expect(names(WindowLevelPreference.self, .spanish) == ["En el escritorio", "Siempre visible"])
        #expect(names(ClaudeBackend.self, .english) == ["Local Claude CLI", "Anthropic API key"])
        #expect(names(ClaudeBackend.self, .spanish) == ["Claude CLI local", "API Key de Anthropic"])
        #expect(names(CaptureMode.self, .english) == [
            "Drag files to the chair manually", "Automatically capture whatever lands on the Desktop",
        ])
        #expect(names(CaptureMode.self, .spanish) == [
            "Arrastrar manualmente a la silla", "Capturar automáticamente lo que llegue al Escritorio",
        ])
    }

    @Test func storageErrors() {
        let error: any Error = ChairStorageError.invalidDestination(URL(filePath: "/tmp"))
        #expect(error.localizedDescription(for: .english) == "The destination folder can't be inside the chair.")
        #expect(error.localizedDescription(for: .spanish)
            == "La carpeta de destino no puede estar dentro de la silla.")
        // Errors from the system keep their own text.
        let system = CocoaError(.fileNoSuchFile)
        #expect(system.localizedDescription(for: .english) == system.localizedDescription)
    }
}
