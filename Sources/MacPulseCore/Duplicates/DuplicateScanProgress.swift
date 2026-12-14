import Foundation

public struct DuplicateScanProgress: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        case enumerating
        case hashing
    }

    public var phase: Phase
    public var filesFound: Int
    public var filesHashed: Int
    public var filesToHash: Int

    public init(phase: Phase = .enumerating, filesFound: Int = 0, filesHashed: Int = 0, filesToHash: Int = 0) {
        self.phase = phase
        self.filesFound = filesFound
        self.filesHashed = filesHashed
        self.filesToHash = filesToHash
    }

    public var fractionCompleted: Double? {
        guard phase == .hashing, filesToHash > 0 else { return nil }
        return min(Double(filesHashed) / Double(filesToHash), 1)
    }
}
