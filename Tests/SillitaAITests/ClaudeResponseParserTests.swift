import Foundation
import SillitaCore
import Testing
@testable import SillitaAI

@Suite struct ClaudeResponseParserTests {
    private let items = ["a.txt", "b.txt", "c.txt"].map { makeItem($0) }
    private static let plan = """
        {
          "summary": "Dos carpetas {ordenadas}",
          "groups": [
            {"folderName": "Trabajo", "reason": "Son \\"informes\\" }", "itemIndices": [1, 3]},
            {"folderName": "Personal", "reason": "Notas", "itemIndices": [2]}
          ]
        }
        """

    private func parse(_ text: String, _ language: ResolvedLanguage = .spanish) throws -> OrganizationPlan {
        try ClaudeResponseParser.parse(text, items: items, destinationRoot: testRoot, language: language)
    }

    /// Folder → item names, in order.
    private func layout(_ plan: OrganizationPlan) -> [String] {
        plan.groups.map { "\($0.folderName): \($0.items.map(\.name).joined(separator: " "))" }
    }

    private func groups(_ groups: [(String, [Any])]) -> String {
        jsonString(["groups": groups.map { ["folderName": $0.0, "itemIndices": $0.1] }])
    }

    @Test(arguments: [
        plan,
        "```json\n\(plan)\n```",
        "```\n\(plan)\n```",
        "Claro, para {tus archivos} propongo:\n\n\(plan)\n\nAvísame si {quieres} cambios.",
        "Usa { como prefiera\n```json\n\(plan)\n```",
        jsonString(["type": "result", "is_error": false, "result": plan]),
        jsonString(["type": "result", "is_error": false, "result": "Aquí está:\n```json\n\(plan)\n```"]),
        jsonString([["type": "system"], ["type": "result", "result": plan]]),
    ])
    func acceptsEveryWrapping(text: String) throws {
        let plan = try parse(text)
        #expect(layout(plan) == ["Trabajo: a.txt c.txt", "Personal: b.txt"])
        #expect(plan.summary == "Dos carpetas {ordenadas}")
        #expect(plan.groups[0].reason == "Son \"informes\" }")
        #expect(plan.source == .claude)
        #expect(plan.destinationRoot == testRoot)
    }

    @Test func keepsFirstAssignmentOfDuplicates() throws {
        let plan = try parse(groups([("A", [1, 1, 2]), ("B", [2, 3])]))
        #expect(layout(plan) == ["A: a.txt b.txt", "B: c.txt"])
    }

    @Test func putsUnassignedItemsInOtros() throws {
        #expect(layout(try parse(groups([("A", [2])]))) == ["A: b.txt", "Otros: a.txt c.txt"])
        #expect(layout(try parse(groups([]))) == ["Otros: a.txt b.txt c.txt"])
        #expect(layout(try parse(groups([("otros", [2])]))) == ["otros: b.txt a.txt c.txt"])
        #expect(try parse(groups([])).groups[0].reason == "Elementos que Claude no clasificó")
    }

    @Test func putsUnassignedItemsInOther() throws {
        let plan = try parse(groups([("A", [2]), ("..", [1])]), .english)
        #expect(layout(plan) == ["A: b.txt", "Other: a.txt c.txt"])
        #expect(try parse(groups([]), .english).groups[0].reason == "Items Claude didn't classify")
    }

    @Test func errorsAreLocalized() {
        func message(_ language: ResolvedLanguage) -> String? {
            do { _ = try parse("", language); return nil } catch { return error.localizedDescription(for: language) }
        }
        #expect(message(.english) == "Unexpected response from Claude: empty response")
        #expect(message(.spanish) == "Respuesta inesperada de Claude: respuesta vacía")
    }

    @Test func ignoresInvalidIndicesAndEmptyGroups() throws {
        let plan = try parse(groups([
            ("Vacía", []), ("Fuera", [0, -1, 4, Int.min, Int.max]), ("A", ["1", 2.5, NSNull(), 2, 3]),
        ]))
        #expect(layout(plan) == ["A: a.txt b.txt c.txt"])
    }

    @Test func mergesGroupsWithTheSameFolder() throws {
        let plan = try parse(groups([("Fotos", [1]), ("fotos ", [2, 3])]))
        #expect(layout(plan) == ["Fotos: a.txt b.txt c.txt"])
    }

    @Test func toleratesMissingFields() throws {
        let plan = try parse(#"{"groups": [{"itemIndices": [1, 2, 3]}, {"folderName": "X"}]}"#)
        #expect(layout(plan) == ["Otros: a.txt b.txt c.txt"])
        #expect(plan.summary == nil)
        #expect(plan.groups[0].reason == nil)
    }

    @Test(arguments: [
        ("Trabajo/2024", "Trabajo-2024"),
        ("Notas: casa", "Notas- casa"),
        ("  Fotos \n", "Fotos"),
        ("Dos\nlíneas", "Dos líneas"),
        ("", "Otros"),
        ("   ", "Otros"),
        ("..", "Otros"),
        ("../../etc", "-..-etc"),
        (".oculta", "oculta"),
    ])
    func sanitizesFolderNames(input: String, expected: String) {
        #expect(ClaudeResponseParser.sanitizedFolderName(input, language: .spanish) == expected)
        let english = expected == "Otros" ? "Other" : expected
        #expect(ClaudeResponseParser.sanitizedFolderName(input, language: .english) == english)
    }

    @Test(arguments: [
        "", "No puedo ayudarte.", "{\"groups\": [", "{\"summary\": \"sin grupos\"}", "[1, 2]",
        jsonString(["type": "result", "is_error": true, "result": "Not logged in"]),
        jsonString(["type": "result", "is_error": true, "subtype": "error_during_execution"]),
    ])
    func rejectsInvalidResponses(text: String) {
        #expect {
            try parse(text)
        } throws: { error in
            if case ClaudeOrganizerError.invalidResponse(let detail) = error { !detail.isEmpty } else { false }
        }
    }
}
