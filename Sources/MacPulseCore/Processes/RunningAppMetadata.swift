import Foundation

struct RunningAppMetadata: Sendable {
    let localizedName: String?
    let bundleIdentifier: String?
    let bundlePath: String?
    let isRegularApp: Bool
}
