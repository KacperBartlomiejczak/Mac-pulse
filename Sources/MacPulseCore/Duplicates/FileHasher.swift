import CryptoKit
import Foundation

/// Strumieniowe liczenie SHA-256 bez wczytywania całego pliku do pamięci.
enum FileHasher {
    /// Ile bajtów z początku pliku czytamy w szybkim, wstępnym porównaniu.
    static let partialLength = 64 * 1024
    private static let chunkSize = 1024 * 1024

    static func sha256(of url: URL, limit: Int? = nil) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        var hasher = SHA256()
        var remaining = limit ?? Int.max
        while remaining > 0 {
            guard let data = try handle.read(upToCount: min(chunkSize, remaining)), !data.isEmpty else { break }
            hasher.update(data: data)
            remaining -= data.count
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
