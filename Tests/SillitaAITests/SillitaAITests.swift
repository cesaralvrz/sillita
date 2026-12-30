import Testing
@testable import SillitaAI

@Test func placeholderAvailabilityCheck() {
    let availability = ClaudeOrganizer.availability()
    #expect(!availability.isCLIAvailable || availability.cliPath != nil)
}
