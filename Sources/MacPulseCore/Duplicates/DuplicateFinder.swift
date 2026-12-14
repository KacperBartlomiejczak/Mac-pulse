import Foundation

/// Czysta logika wykrywania duplikatów i starych plików (bez dostępu do UI).
///
/// Duplikaty szukamy w trzech krokach, od najtańszego:
/// 1. ten sam rozmiar, 2. ten sam skrót początku pliku (64 KB), 3. ten sam skrót całej zawartości.
enum DuplicateFinder {
    typealias Hasher = (_ url: URL, _ limit: Int?) throws -> String

    static func findDuplicates(
        in files: [ScannedFile],
        hasher: Hasher = { try FileHasher.sha256(of: $0, limit: $1) },
        isCancelled: () -> Bool = { false },
        progress: (_ hashed: Int, _ total: Int) -> Void = { _, _ in }
    ) throws -> [DuplicateGroup] {
        let sizeGroups = Dictionary(grouping: files.filter { $0.sizeBytes > 0 }, by: \.sizeBytes)
            .values
            .filter { $0.count > 1 }

        let total = sizeGroups.reduce(0) { $0 + $1.count }
        var hashed = 0
        var groups: [DuplicateGroup] = []

        func hashGroup(_ candidates: [ScannedFile], limit: Int?) throws -> [String: [ScannedFile]] {
            var buckets: [String: [ScannedFile]] = [:]
            for file in candidates {
                if isCancelled() { throw CancellationError() }
                // Pliku nie da się odczytać (brak uprawnień, zniknął) — pomijamy go.
                guard let digest = try? hasher(file.url, limit) else { continue }
                buckets[digest, default: []].append(file)
            }
            return buckets
        }

        for sizeGroup in sizeGroups {
            let size = sizeGroup[0].sizeBytes
            let partial = try hashGroup(sizeGroup, limit: FileHasher.partialLength)
            hashed += sizeGroup.count
            progress(hashed, total)

            for (partialDigest, candidates) in partial where candidates.count > 1 {
                // Mały plik został już przeczytany w całości — skrót częściowy jest pełnym.
                let full = size <= UInt64(FileHasher.partialLength)
                    ? [partialDigest: candidates]
                    : try hashGroup(candidates, limit: nil)
                for (digest, matches) in full where matches.count > 1 {
                    groups.append(DuplicateGroup(id: "\(size)-\(digest)", sizeBytes: size, files: matches))
                }
            }
        }

        return groups.sorted {
            if $0.wastedBytes != $1.wastedBytes { return $0.wastedBytes > $1.wastedBytes }
            return $0.id < $1.id
        }
    }

    /// Duże pliki nieotwierane od `age`, posortowane od największego.
    static func staleFiles(
        in files: [ScannedFile],
        olderThan age: StaleFileAge,
        minimumSize: UInt64,
        now: Date,
        calendar: Calendar = .current
    ) -> [ScannedFile] {
        let cutoff = age.cutoffDate(from: now, calendar: calendar)
        return files
            .filter { $0.sizeBytes >= minimumSize && $0.lastActivityDate < cutoff }
            .sorted { $0.sizeBytes > $1.sizeBytes }
    }
}
