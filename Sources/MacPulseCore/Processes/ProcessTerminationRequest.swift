import Foundation

public struct ProcessTerminationRequest: Identifiable, Sendable, Equatable {
    public var id: String { "\(process.pid)-\(mode.rawValue)" }

    public let process: ProcessEntry
    public let mode: ProcessTerminationMode

    public init(process: ProcessEntry, mode: ProcessTerminationMode) {
        self.process = process
        self.mode = mode
    }
}
