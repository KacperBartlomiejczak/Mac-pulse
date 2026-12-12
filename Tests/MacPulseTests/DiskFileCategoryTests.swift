import Foundation
import MacPulseCore
import Testing

@Suite("DiskFileCategory")
struct DiskFileCategoryTests {
    @Test(
        "Classifies common extensions into expected categories",
        arguments: [
            ("mp4", DiskFileCategory.video),
            ("MOV", DiskFileCategory.video),
            ("mp3", DiskFileCategory.audio),
            ("flac", DiskFileCategory.audio),
            ("png", DiskFileCategory.image),
            ("HEIC", DiskFileCategory.image),
            ("zip", DiskFileCategory.archive),
            ("tar", DiskFileCategory.archive),
            ("dmg", DiskFileCategory.diskImage),
            ("iso", DiskFileCategory.diskImage),
            ("pdf", DiskFileCategory.document),
            ("docx", DiskFileCategory.document),
            ("unknownext123", DiskFileCategory.other),
            ("", DiskFileCategory.other)
        ]
    )
    func classifiesExtensions(ext: String, expected: DiskFileCategory) {
        #expect(DiskFileCategory.classify(fileExtension: ext) == expected)
    }

    @Test("Classifies from file URL")
    func classifiesFromURL() {
        let movieURL = URL(fileURLWithPath: "/Users/test/Movies/gameplay.mkv")
        let archiveURL = URL(fileURLWithPath: "/Users/test/Downloads/backup.7z")
        #expect(DiskFileCategory.classify(url: movieURL) == .video)
        #expect(DiskFileCategory.classify(url: archiveURL) == .archive)
    }
}
