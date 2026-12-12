import Foundation

public struct DiskScanProgress: Equatable, Sendable {
    public let scannedFilesCount: Int
    public let scannedDirectoriesCount: Int
    public let totalScannedBytes: UInt64
    public let permissionDeniedCount: Int
    public let currentPath: String

    public init(
        scannedFilesCount: Int = 0,
        scannedDirectoriesCount: Int = 0,
        totalScannedBytes: UInt64 = 0,
        permissionDeniedCount: Int = 0,
        currentPath: String = ""
    ) {
        self.scannedFilesCount = scannedFilesCount
        self.scannedDirectoriesCount = scannedDirectoriesCount
        self.totalScannedBytes = totalScannedBytes
        self.permissionDeniedCount = permissionDeniedCount
        self.currentPath = currentPath
    }
}
