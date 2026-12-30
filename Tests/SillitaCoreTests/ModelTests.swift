import Foundation
import Testing
@testable import SillitaCore

@Suite struct ChairStageTests {
    @Test(arguments: [
        (-1, ChairStage.empty), (0, .empty), (1, .light), (5, .light),
        (6, .medium), (19, .medium), (20, .overflow), (500, .overflow),
    ])
    func thresholds(count: Int, expected: ChairStage) {
        #expect(ChairStage.stage(for: count) == expected)
    }

    @Test func assetNames() {
        #expect(ChairStage.allCases.map(\.assetName)
            == ["chair_empty", "chair_light", "chair_medium", "chair_overflow"])
        #expect(Set(ChairStage.allCases.map(\.statusSubtitle)).count == 4)
    }

    @Test(arguments: [
        (ChairSkin.classic, ["chair_empty", "chair_light", "chair_medium", "chair_overflow"]),
        (.pixel, ["chair_pixel_empty", "chair_pixel_light", "chair_pixel_medium", "chair_pixel_overflow"]),
        (.clay, ["chair_clay_empty", "chair_clay_light", "chair_clay_medium", "chair_clay_overflow"]),
    ])
    func skinAssetNames(skin: ChairSkin, expected: [String]) {
        #expect(ChairStage.allCases.map { $0.assetName(for: skin) } == expected)
    }
}

@Suite struct FileCategoryTests {
    @Test(arguments: [
        "Captura de pantalla 2025-01-02 a las 10.11.12.png",
        "Captura de Pantalla 2020-01-02 a la(s) 10.11.12.png",
        "Captura 2025-03-04.jpg",
        "Screenshot 2025-01-02 at 9.41.00\u{202F}PM.png",
        "Screen Shot 2019-01-02 at 10.11.12.png",
        "screenshot.heic",
        "Screenshot 2025-01-02.pdf",
    ])
    func screenshots(name: String) {
        #expect(FileCategory.categorize(url: URL(filePath: "/tmp/\(name)"), isDirectory: false) == .screenshots)
    }

    @Test(arguments: [
        ("vacaciones.JPG", FileCategory.images), ("Captura del pez.png", .images),
        ("factura.pdf", .documents), ("Screenshot notes.txt", .documents), ("notas.md", .documents),
        ("Screen Recording 2025.mov", .videos), ("tema.mp3", .audio), ("cosas.zip", .archives),
        ("app.dmg", .archives), ("main.swift", .code), ("index.ts", .code),
        ("sin extension", .other), ("raro.zzzqq", .other),
    ])
    func files(name: String, expected: FileCategory) {
        #expect(FileCategory.categorize(url: URL(filePath: "/tmp/\(name)"), isDirectory: false) == expected)
    }

    @Test(arguments: [
        ("Proyecto", FileCategory.folders), ("fotos.png", .folders), ("Captura de pantalla", .folders),
        ("Informe.pages", .documents), ("Sillita.xcodeproj", .code), ("Safari.app", .other),
    ])
    func directories(name: String, expected: FileCategory) {
        #expect(FileCategory.categorize(url: URL(filePath: "/tmp/\(name)"), isDirectory: true) == expected)
    }

    @Test func displayNames() {
        #expect(FileCategory.allCases.map { $0.displayName(for: .english) } == [
            "Screenshots", "Images", "Documents", "Videos", "Audio",
            "Folders", "Archives", "Code", "Other",
        ])
        #expect(FileCategory.allCases.map { $0.displayName(for: .spanish) } == [
            "Capturas", "Imágenes", "Documentos", "Vídeos", "Audio",
            "Carpetas", "Comprimidos", "Código", "Otros",
        ])
        #expect(FileCategory.allCases.allSatisfy { !$0.symbolName.isEmpty })
    }
}

@Suite struct SillitaItemTests {
    @Test func formattedSize() {
        var item = makeItem("a.txt", size: 2_000_000)
        #expect(item.formattedSize == ByteCountFormatter.string(fromByteCount: 2_000_000, countStyle: .file))
        for (size, expected) in [(Int64(0), "0 bytes"), (1, "1 byte"), (999, "999 bytes")] {
            item.fileSize = size
            #expect(item.formattedSize(for: .english) == expected)
            #expect(item.formattedSize(for: .spanish) == expected)
        }
        for (count, english, spanish) in [
            (0, "0 items", "0 archivos"), (1, "1 item", "1 archivo"), (12, "12 items", "12 archivos"),
        ] {
            item.childCount = count
            #expect(item.formattedSize(for: .english) == english)
            #expect(item.formattedSize(for: .spanish) == spanish)
        }
    }

    @Test func codableRoundTrip() throws {
        let item = makeItem("a.txt")
        #expect(try JSONDecoder().decode(SillitaItem.self, from: JSONEncoder().encode(item)) == item)
    }
}

@Suite struct LocalOrganizerTests {
    private let root = URL(filePath: "/tmp/Destino")

    @Test func groupsByCountWithOtherLast() {
        let items = ["a.zz1", "b.zz1", "c.zz1", "d.zz1", "1.png", "2.pdf", "3.pdf"].map { makeItem($0) }
        let plan = LocalOrganizer.buildPlan(for: items, destinationRoot: root, language: .spanish)
        #expect(plan.groups.map(\.folderName) == ["Documentos", "Imágenes", "Otros"])
        #expect(plan.groups.map(\.items.count) == [2, 1, 4])
        #expect(plan.groups.allSatisfy { $0.isEnabled })
        #expect(plan.source == .local)
        #expect(plan.destinationRoot == root)
        #expect(plan.summary == "7 elementos en 3 carpetas")

        let english = LocalOrganizer.buildPlan(for: items, destinationRoot: root, language: .english)
        #expect(english.groups.map(\.folderName) == ["Documents", "Images", "Other"])
        #expect(english.groups.map(\.items) == plan.groups.map(\.items))
        #expect(english.summary == "7 items in 3 folders")
    }

    @Test func singularSummary() {
        let items = [makeItem("a.png")]
        func summary(_ language: ResolvedLanguage) -> String? {
            LocalOrganizer.buildPlan(for: items, destinationRoot: root, language: language).summary
        }
        #expect(summary(.english) == "1 item in 1 folder")
        #expect(summary(.spanish) == "1 elemento en 1 carpeta")
    }

    @Test func tiesAreDeterministic() {
        let items = ["a.swift", "a.mp3", "a.png"].map { makeItem($0) }
        let plan = LocalOrganizer.buildPlan(for: items, destinationRoot: root, language: .spanish)
        #expect(plan.groups.map(\.folderName) == ["Imágenes", "Audio", "Código"])
    }

    @Test func emptyInput() {
        let plan = LocalOrganizer.buildPlan(for: [], destinationRoot: root)
        #expect(plan.groups.isEmpty)
        #expect(plan.summary == nil)
    }
}
