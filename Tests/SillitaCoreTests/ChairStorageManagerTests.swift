import Foundation
import Testing
@testable import SillitaCore

@MainActor
@Suite struct ChairStorageManagerTests {
    private let box: Sandbox
    private let manager: ChairStorageManager

    init() throws {
        box = try Sandbox()
        manager = box.makeManager()
    }

    private func plan(_ groups: [OrganizationGroup]) -> OrganizationPlan {
        OrganizationPlan(groups: groups, source: .local, destinationRoot: box.destination)
    }

    // MARK: Adding

    @Test func addMovesFileAndRecordsOrigin() throws {
        let source = try box.file("nota.txt", "hola")
        let added = manager.addItems(from: [source])
        let item = try #require(added.first)
        #expect(manager.items == [item])
        #expect(item.name == "nota.txt")
        #expect(item.fileSize == 4)
        #expect(item.category == .documents)
        #expect(item.originalPath == source.path)
        #expect(box.text(item.url) == "hola")
        #expect(!FileSystemSupport.exists(source))
        #expect(manager.chairStage == .light)
        #expect(manager.totalSize == 4)
    }

    @Test func addCanCopy() throws {
        let source = try box.file("nota.txt")
        #expect(manager.addItems(from: [source], moveFiles: false).count == 1)
        #expect(FileSystemSupport.exists(source))
    }

    @Test func addNeverOverwrites() throws {
        for index in 1...3 {
            manager.addItems(from: [try box.file("a.txt", "\(index)")])
        }
        #expect(box.names(in: box.storage) == ["a (2).txt", "a (3).txt", "a.txt"])
        #expect(box.text(box.storage.appending(path: "a.txt")) == "1")
        #expect(box.text(box.storage.appending(path: "a (3).txt")) == "3")
    }

    @Test func folderCollisionKeepsDots() throws {
        for _ in 1...2 {
            try box.file("v1.2/uno.txt")
            try box.file("v1.2/dos.txt")
            try box.file("v1.2/.DS_Store")
            manager.addItems(from: [box.desktop.appending(path: "v1.2")])
        }
        #expect(box.names(in: box.storage) == ["v1.2", "v1.2 (2)"])
        let folder = try #require(manager.items.first)
        #expect(folder.isDirectory)
        #expect(folder.category == .folders)
        #expect(folder.childCount == 2)
        #expect(folder.fileSize == 3)
        #expect(folder.formattedSize == "2 archivos")
    }

    @Test func addSkipsInvalidSources() throws {
        let item = try #require(manager.addItems(from: [try box.file("a.txt")]).first)
        let rejected = [
            item.url,                                  // already on the chair
            box.root,                                  // contains the chair
            box.storage,                               // the chair itself
            box.desktop.appending(path: "nope.txt"),   // missing
            try box.file("x.crdownload"), try box.file("y.download"),
            try box.file("z.part"), try box.file("w.tmp"), try box.file(".oculto"),
        ]
        #expect(manager.addItems(from: rejected).isEmpty)
        #expect(manager.items == [item])
    }

    @Test func sweepIgnoresHiddenAndTemporary() throws {
        for name in ["a.txt", "b.png", ".DS_Store", ".localized", "c.crdownload"] { try box.file(name) }
        #expect(Set(manager.sweepDesktop().map(\.name)) == ["a.txt", "b.png"])
        #expect(box.names(in: box.desktop) == [".DS_Store", ".localized", "c.crdownload"])
    }

    // MARK: Loading and metadata

    @Test func metadataSurvivesReload() throws {
        manager.addItems(from: [try box.file("primero.txt")])
        manager.addItems(from: [try box.file("segundo.txt")])
        #expect(manager.items.map(\.name) == ["segundo.txt", "primero.txt"])
        #expect(box.makeManager().items == manager.items)
    }

    @Test func loadReconcilesWithDisk() throws {
        let item = try #require(manager.addItems(from: [try box.file("a.txt")]).first)
        try FileManager.default.removeItem(at: item.url)
        try box.file("externo.txt", in: box.storage)
        try box.file(".DS_Store", in: box.storage)
        manager.loadItems()
        #expect(manager.items.map(\.name) == ["externo.txt"])
        #expect(manager.items.first?.originalPath == nil)
    }

    @Test func corruptMetadataDoesNotLoseFiles() throws {
        manager.addItems(from: [try box.file("a.txt")])
        try Data("{nope".utf8).write(to: box.metadata)
        #expect(box.makeManager().items.map(\.name) == ["a.txt"])
    }

    // MARK: Trash and restore

    @Test func trashRemovesOnlyChairItems() throws {
        var trashed: [String] = []
        manager.trashFile = {
            trashed.append($0.lastPathComponent)
            try FileManager.default.removeItem(at: $0)
        }
        let item = try #require(manager.addItems(from: [try box.file("a.txt")]).first)
        let foreign = makeItem("ajeno.txt")
        #expect(throws: ChairStorageError.self) { try manager.moveToTrash([foreign, item]) }
        #expect(trashed == ["a.txt"])
        #expect(manager.items.isEmpty)
        #expect(box.makeManager().items.isEmpty)
    }

    @Test func reportsMissingItemsInTheGivenLanguage() {
        func message(_ language: ResolvedLanguage) -> String? {
            do {
                try manager.restoreToDesktop([makeItem("a.txt")], language: language)
                return nil
            } catch {
                return error.localizedDescription(for: language)
            }
        }
        #expect(message(.english) == "a.txt: no longer on the chair.")
        #expect(message(.spanish) == "a.txt: ya no está en la silla.")
    }

    @Test func failedTrashKeepsItem() throws {
        manager.trashFile = { _ in throw CocoaError(.fileWriteNoPermission) }
        let added = manager.addItems(from: [try box.file("a.txt")])
        #expect(throws: ChairStorageError.self) { try manager.moveToTrash(added) }
        #expect(manager.items == added)
    }

    @Test func restoreToOriginalFolderWithCollision() throws {
        let folder = box.root.appending(path: "Trabajo")
        let source = try box.file("a.txt", "viejo", in: folder)
        let added = manager.addItems(from: [source])
        try box.file("a.txt", "nuevo", in: folder)
        try manager.restoreToDesktop(added)
        #expect(box.text(source) == "nuevo")
        #expect(box.text(folder.appending(path: "a (2).txt")) == "viejo")
        #expect(manager.items.isEmpty)
    }

    @Test func restoreRecoversOriginalName() throws {
        manager.addItems(from: [try box.file("a.txt", "1")])
        let second = manager.addItems(from: [try box.file("a.txt", "2")])
        #expect(second.first?.name == "a (2).txt")
        try manager.restoreToDesktop(second)
        #expect(box.text(box.desktop.appending(path: "a.txt")) == "2")
    }

    @Test func restoreFallsBackToDesktop() throws {
        let folder = box.root.appending(path: "Temporal")
        let added = manager.addItems(from: [try box.file("a.txt", in: folder)])
        try FileManager.default.removeItem(at: folder)
        try manager.restoreToDesktop(added)
        #expect(box.names(in: box.desktop) == ["a.txt"])
    }

    // MARK: Organizing

    @Test func executesEnabledGroupsAndUndoes() throws {
        for name in ["a.pdf", "b.pdf", "c.png"] { manager.addItems(from: [try box.file(name, name)]) }
        let before = manager.items
        try box.file("Documentos/a.pdf", "existente", in: box.destination)

        var plan = LocalOrganizer.buildPlan(
            for: manager.items, destinationRoot: box.destination, language: .spanish)
        plan.groups.append(OrganizationGroup(folderName: "Vacía", items: []))
        let result = try manager.executeOrganizationPlan(plan)

        #expect(result.movedCount == 3)
        #expect(result.movedPairs.count == 3)
        #expect(result.errors.isEmpty)
        #expect(result.createdFolders.map(\.lastPathComponent) == ["Imágenes"])
        #expect(manager.items.isEmpty)
        #expect(box.names(in: box.destination) == ["Documentos", "Imágenes"])
        let documents = box.destination.appending(path: "Documentos")
        #expect(box.names(in: documents) == ["a (2).pdf", "a.pdf", "b.pdf"])
        #expect(box.text(documents.appending(path: "a.pdf")) == "existente")

        try manager.undoOrganization(result)
        // Same ids, names, dates and origins as before.
        #expect(manager.items == before)
        #expect(box.makeManager().items == before)
        #expect(box.names(in: documents) == ["a.pdf"])
        #expect(box.names(in: box.destination) == ["Documentos"])
    }

    @Test func disabledGroupsStay() throws {
        let added = manager.addItems(from: [try box.file("a.pdf")])
        let result = try manager.executeOrganizationPlan(
            plan([OrganizationGroup(folderName: "Docs", items: added, isEnabled: false)]))
        #expect(result.movedCount == 0)
        #expect(manager.items == added)
        #expect(box.names(in: box.destination).isEmpty)
    }

    @Test func undoSkipsMissingFilesAndKeepsUsedFolders() throws {
        let added = manager.addItems(from: [try box.file("a.pdf"), try box.file("b.pdf")])
        let result = try manager.executeOrganizationPlan(
            plan([OrganizationGroup(folderName: "Docs", items: added)]))
        let docs = box.destination.appending(path: "Docs")
        try FileManager.default.removeItem(at: docs.appending(path: "a.pdf"))
        try box.file("mio.txt", in: docs)
        try manager.undoOrganization(result)
        #expect(manager.items.map(\.name) == ["b.pdf"])
        #expect(box.names(in: docs) == ["mio.txt"])
    }

    @Test func folderNamesCannotEscapeDestination() throws {
        let added = manager.addItems(from: [try box.file("a.pdf")])
        let result = try manager.executeOrganizationPlan(
            plan([OrganizationGroup(folderName: "../../fuera", items: added)]))
        let destination = try #require(result.movedPairs.first).to
        #expect(destination.path.hasPrefix(box.destination.path + "/"))
        #expect(destination.deletingLastPathComponent().deletingLastPathComponent().path == box.destination.path)
        #expect(FileSystemSupport.sanitizedFolderName("..", language: .english) == "Other")
        #expect(FileSystemSupport.sanitizedFolderName("..", language: .spanish) == "Otros")
        #expect(FileSystemSupport.sanitizedFolderName(" Facturas 2025 ") == "Facturas 2025")
    }

    @Test func reportsPartialFailures() throws {
        let added = manager.addItems(from: [try box.file("a.pdf"), try box.file("b.pdf")])
        try FileManager.default.removeItem(at: added[0].url)
        let result = try manager.executeOrganizationPlan(
            plan([OrganizationGroup(folderName: "Docs", items: added)]))
        #expect(result.movedCount == 1)
        #expect(result.errors.count == 1)
    }

    @Test func rejectsDestinationInsideChair() throws {
        let plan = OrganizationPlan(
            groups: [], source: .claude, destinationRoot: box.storage.appending(path: "dentro"))
        #expect(throws: ChairStorageError.self) { try manager.executeOrganizationPlan(plan) }
    }
}
