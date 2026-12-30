import Foundation
import SillitaCore

/// Turns Claude's answer into an ``OrganizationPlan`` that contains every input item once.
public enum ClaudeResponseParser {
    /// - Parameters:
    ///   - response: Raw JSON, JSON surrounded by prose or code fences, or the envelope
    ///     printed by `claude --output-format json`.
    ///   - items: The items in the order given to ``ClaudePromptBuilder``.
    ///   - language: Language of the fallback folder and of the errors.
    /// - Throws: ``ClaudeOrganizerError/invalidResponse(_:)``.
    public static func parse(
        _ response: String,
        items: [SillitaItem],
        destinationRoot: URL,
        language: ResolvedLanguage = .current
    ) throws -> OrganizationPlan {
        var text = response
        if let envelope = CLIEnvelope(response, language: language) {
            guard !envelope.isError else {
                throw ClaudeOrganizerError.invalidResponse(excerpt(envelope.result))
            }
            text = envelope.result
        }
        guard let payload = findPayload(in: text) else {
            let detail = excerpt(text)
            throw ClaudeOrganizerError.invalidResponse(detail.isEmpty
                ? language.text("empty response", "respuesta vacía")
                : language.text(
                    "it doesn't contain a valid JSON plan. \(detail)",
                    "no contiene un plan en JSON válido. \(detail)"))
        }

        let summary = payload.summary?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return OrganizationPlan(
            groups: makeGroups(from: payload, items: items, language: language),
            summary: summary.isEmpty ? nil : summary,
            source: .claude,
            destinationRoot: destinationRoot
        )
    }

    /// Makes a single, visible folder name out of whatever Claude proposed.
    static func sanitizedFolderName(_ name: String, language: ResolvedLanguage) -> String {
        let replaced = name
            .replacing(/[\/:]/, with: "-")
            .components(separatedBy: .controlCharacters.union(.newlines))
            .joined(separator: " ")
        // Leading dots would mean a hidden folder or a relative path.
        let visible = replaced.drop { $0 == "." || $0.isWhitespace }
        let cleaned = visible.prefix(80).trimmingCharacters(in: .whitespaces)
        return cleaned.isEmpty ? FileCategory.other.displayName(for: language) : cleaned
    }

    // MARK: - Mapping

    private static func makeGroups(
        from payload: Payload, items: [SillitaItem], language: ResolvedLanguage
    ) -> [OrganizationGroup] {
        var groups: [OrganizationGroup] = []
        // Same-named groups end up in the same folder, and macOS ignores case.
        func add(_ newItems: [SillitaItem], to folderName: String, reason: String?) {
            guard !newItems.isEmpty else { return }
            let key = folderName.lowercased()
            if let existing = groups.firstIndex(where: { $0.folderName.lowercased() == key }) {
                groups[existing].items += newItems
            } else {
                groups.append(OrganizationGroup(folderName: folderName, reason: reason, items: newItems))
            }
        }

        var unassigned = Set(items.indices)
        for group in payload.groups {
            let assigned = group.itemIndices.compactMap { index -> SillitaItem? in
                guard index >= 1, unassigned.remove(index - 1) != nil else { return nil }
                return items[index - 1]
            }
            let reason = group.reason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let folderName = sanitizedFolderName(group.folderName, language: language)
            add(assigned, to: folderName, reason: reason.isEmpty ? nil : reason)
        }
        add(unassigned.sorted().map { items[$0] }, to: FileCategory.other.displayName(for: language),
            reason: language.text("Items Claude didn't classify", "Elementos que Claude no clasificó"))
        return groups
    }

    // MARK: - Extraction

    /// Returns the first JSON object in the text that looks like a plan.
    private static func findPayload(in text: String) -> Payload? {
        let bytes = Array(text.utf8)
        let decoder = JSONDecoder()
        for start in bytes.indices where bytes[start] == UInt8(ascii: "{") {
            if let end = objectEnd(in: bytes, from: start),
               let payload = try? decoder.decode(Payload.self, from: Data(bytes[start...end])) {
                return payload
            }
        }
        return nil
    }

    /// Index of the brace closing the one at `start`, ignoring braces inside strings.
    private static func objectEnd(in bytes: [UInt8], from start: Int) -> Int? {
        var depth = 0
        var inString = false
        var isEscaped = false
        for index in start..<bytes.count {
            let byte = bytes[index]
            if isEscaped {
                isEscaped = false
            } else if inString {
                if byte == UInt8(ascii: "\\") { isEscaped = true }
                if byte == UInt8(ascii: "\"") { inString = false }
            } else if byte == UInt8(ascii: "\"") {
                inString = true
            } else if byte == UInt8(ascii: "{") {
                depth += 1
            } else if byte == UInt8(ascii: "}") {
                depth -= 1
                if depth == 0 { return index }
            }
        }
        return nil
    }

    private static func excerpt(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count > 200 ? "\(trimmed.prefix(200))…" : trimmed
    }

    // MARK: - Wire format

    /// Only `groups` is required; everything else tolerates omissions and wrong types.
    private struct Payload: Decodable {
        let summary: String?
        let groups: [Group]

        enum CodingKeys: CodingKey { case summary, groups }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            summary = try? container.decode(String.self, forKey: .summary)
            groups = try container.decode([Group].self, forKey: .groups)
        }
    }

    private struct Group: Decodable {
        let folderName: String
        let reason: String?
        let itemIndices: [Int]

        enum CodingKeys: CodingKey { case folderName, reason, itemIndices }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            folderName = (try? container.decode(String.self, forKey: .folderName)) ?? ""
            reason = try? container.decode(String.self, forKey: .reason)
            let indices = try? container.decode([LenientIndex].self, forKey: .itemIndices)
            itemIndices = (indices ?? []).compactMap(\.value)
        }
    }

    /// Accepts `1` and `"1"`; anything else is ignored.
    private struct LenientIndex: Decodable {
        let value: Int?

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            value = (try? container.decode(Int.self))
                ?? (try? container.decode(String.self)).flatMap { Int($0) }
        }
    }
}

/// Final message printed by `claude -p --output-format json`.
struct CLIEnvelope {
    let result: String
    let isError: Bool

    /// Returns `nil` if the text is not an envelope.
    init?(_ text: String, language: ResolvedLanguage) {
        guard let json = try? JSONSerialization.jsonObject(with: Data(text.utf8)) else { return nil }
        // Verbose mode prints an array of events that ends with the result.
        let object = json as? [String: Any]
            ?? (json as? [[String: Any]])?.last { $0["type"] as? String == "result" }
        guard let object, object["groups"] == nil else { return nil }

        let isError = object["is_error"] as? Bool ?? false
        if let result = object["result"] as? String {
            self.result = result
        } else if isError {
            result = object["subtype"] as? String ?? language.text("unknown error", "error desconocido")
        } else {
            return nil
        }
        self.isError = isError
    }
}
