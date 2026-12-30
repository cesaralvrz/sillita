import Foundation
import Testing
@testable import SillitaAI

@Suite struct KeychainStoreTests {
    /// Uses the real Keychain, under a throwaway service.
    @Test func savesReplacesAndDeletes() throws {
        let store = emptyKeychain()
        defer { try? store.deleteAPIKey() }
        #expect(store.loadAPIKey() == nil)
        #expect(!ClaudeOrganizer.availability(keychain: store).hasAPIKey)

        try store.saveAPIKey(" clave-ñ-1\n")
        #expect(store.loadAPIKey() == "clave-ñ-1")
        try store.saveAPIKey("clave-2")
        #expect(store.loadAPIKey() == "clave-2")
        #expect(ClaudeOrganizer.availability(keychain: store).hasAPIKey)

        try store.deleteAPIKey()
        #expect(store.loadAPIKey() == nil)
        try store.deleteAPIKey()
    }

    @Test func rejectsBlankKey() {
        #expect(throws: KeychainError.emptyKey) { try emptyKeychain().saveAPIKey(" \n") }
        #expect(KeychainError.unexpectedStatus(-25293).errorDescription?.contains("-25293") == true)
        #expect(KeychainError.emptyKey.description(for: .english) == "The API key is empty.")
        #expect(KeychainError.emptyKey.description(for: .spanish) == "La API Key está vacía.")
    }
}
