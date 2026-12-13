import Foundation

public enum GitHubUpdateError: LocalizedError, Sendable, Equatable {
    case invalidResponse
    case httpError(Int)
    case invalidVersionTag(String)
    case missingDownloadAsset

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            L10n.text(
                "Nieprawidłowa odpowiedź serwera GitHub.",
                en: "Invalid response from GitHub."
            )
        case .httpError(let code):
            L10n.text(
                "Błąd GitHub API (HTTP \(code)). Spróbuj ponownie za chwilę.",
                en: "GitHub API error (HTTP \(code)). Please try again shortly."
            )
        case .invalidVersionTag(let tag):
            L10n.text(
                "Nie udało się odczytać numeru wersji z tagu „\(tag)”.",
                en: "Could not parse semantic version from tag “\(tag)”."
            )
        case .missingDownloadAsset:
            L10n.text(
                "To wydanie na GitHubie nie zawiera pliku instalatora (.dmg).",
                en: "This GitHub release does not contain a .dmg installer asset."
            )
        }
    }
}

public struct GitHubReleaseUpdateService: AppUpdateProviding {
    public static let defaultOwner = "KacperBartlomiejczak"
    public static let defaultRepo = "Mac-pulse"

    public let owner: String
    public let repo: String
    public let downloadsDirectory: URL

    public init(
        owner: String = defaultOwner,
        repo: String = defaultRepo,
        downloadsDirectory: URL? = nil
    ) {
        self.owner = owner
        self.repo = repo
        self.downloadsDirectory = downloadsDirectory
            ?? FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }

    public var latestReleaseAPIURL: URL {
        URL(string: "https://api.github.com/repos/\(owner)/\(repo)/releases/latest")!
    }

    public func fetchLatestRelease() async throws -> AppReleaseInfo {
        var request = URLRequest(url: latestReleaseAPIURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("MacPulse-Updater/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubUpdateError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw GitHubUpdateError.httpError(http.statusCode)
        }

        return try Self.parseReleaseJSON(data)
    }

    public func downloadRelease(
        _ release: AppReleaseInfo,
        onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void
    ) async throws -> URL {
        guard let downloadURL = release.dmgDownloadURL else {
            throw GitHubUpdateError.missingDownloadAsset
        }

        var request = URLRequest(url: downloadURL)
        request.setValue("MacPulse-Updater/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 300

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubUpdateError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw GitHubUpdateError.httpError(http.statusCode)
        }

        let expectedBytes = max(response.expectedContentLength, release.dmgSizeBytes ?? 0)
        let fileName = release.dmgAssetName ?? "MacPulse-\(release.version).dmg"
        try FileManager.default.createDirectory(at: downloadsDirectory, withIntermediateDirectories: true)

        let destinationURL = downloadsDirectory.appendingPathComponent(fileName, isDirectory: false)
        let tempURL = downloadsDirectory.appendingPathComponent(".\(fileName).download", isDirectory: false)

        if FileManager.default.fileExists(atPath: tempURL.path) {
            try? FileManager.default.removeItem(at: tempURL)
        }
        FileManager.default.createFile(atPath: tempURL.path, contents: nil)

        let fileHandle = try FileHandle(forWritingTo: tempURL)
        var downloadedBytes: Int64 = 0
        var chunk = Data()
        chunk.reserveCapacity(65_536)

        do {
            for try await byte in bytes {
                try Task.checkCancellation()
                chunk.append(byte)
                if chunk.count >= 65_536 {
                    try fileHandle.write(contentsOf: chunk)
                    downloadedBytes += Int64(chunk.count)
                    chunk.removeAll(keepingCapacity: true)
                    let progress = expectedBytes > 0
                        ? min(Double(downloadedBytes) / Double(expectedBytes), 1.0)
                        : 0
                    onProgress(progress, downloadedBytes, expectedBytes)
                }
            }

            if !chunk.isEmpty {
                try fileHandle.write(contentsOf: chunk)
                downloadedBytes += Int64(chunk.count)
            }
            try fileHandle.close()
        } catch {
            try? fileHandle.close()
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        }

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try? FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.moveItem(at: tempURL, to: destinationURL)
        onProgress(1.0, downloadedBytes, max(expectedBytes, downloadedBytes))
        return destinationURL
    }

    public static func parseReleaseJSON(_ data: Data) throws -> AppReleaseInfo {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(GitHubReleasePayload.self, from: data)

        guard let version = SemanticVersion(parsing: payload.tagName) else {
            throw GitHubUpdateError.invalidVersionTag(payload.tagName)
        }

        let dmgAsset = payload.assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") })
            ?? payload.assets.first(where: { $0.name.lowercased().hasSuffix(".zip") })

        return AppReleaseInfo(
            version: version,
            tagName: payload.tagName,
            title: payload.name?.isEmpty == false ? payload.name! : "MacPulse \(payload.tagName)",
            releaseNotes: payload.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            htmlURL: payload.htmlURL,
            dmgAssetName: dmgAsset?.name,
            dmgDownloadURL: dmgAsset?.browserDownloadURL,
            dmgSizeBytes: dmgAsset?.size,
            publishedAt: payload.publishedAt
        )
    }
}

private struct GitHubReleasePayload: Decodable {
    let tagName: String
    let name: String?
    let body: String?
    let htmlURL: URL
    let publishedAt: Date?
    let assets: [GitHubAssetPayload]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case htmlURL = "html_url"
        case publishedAt = "published_at"
        case assets
    }
}

private struct GitHubAssetPayload: Decodable {
    let name: String
    let size: Int64
    let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case size
        case browserDownloadURL = "browser_download_url"
    }
}
