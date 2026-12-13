import Foundation

public struct WiFiStatusInfo: Sendable, Equatable {
    public let isConnected: Bool
    public let interfaceName: String
    public let ssid: String?
    public let rssiDbm: Int?
    public let noiseDbm: Int?
    public let transmitRateMbps: Double?
    public let channelNumber: Int?
    public let localIPv4: String?
    public let publicIPv4: String?

    public init(
        isConnected: Bool = false,
        interfaceName: String = "en0",
        ssid: String? = nil,
        rssiDbm: Int? = nil,
        noiseDbm: Int? = nil,
        transmitRateMbps: Double? = nil,
        channelNumber: Int? = nil,
        localIPv4: String? = nil,
        publicIPv4: String? = nil
    ) {
        self.isConnected = isConnected
        self.interfaceName = interfaceName
        self.ssid = ssid
        self.rssiDbm = rssiDbm
        self.noiseDbm = noiseDbm
        self.transmitRateMbps = transmitRateMbps
        self.channelNumber = channelNumber
        self.localIPv4 = localIPv4
        self.publicIPv4 = publicIPv4
    }

    public var signalLoadLevel: ResourceLoadLevel {
        guard let rssiDbm else { return .optimal }
        if rssiDbm >= -60 {
            return .optimal
        } else if rssiDbm >= -75 {
            return .elevated
        }
        return .critical
    }

    public var signalQualityLabel: String {
        guard let rssiDbm else {
            return isConnected
                ? L10n.text("Połączono", en: "Connected")
                : L10n.text("Rozłączono", en: "Disconnected")
        }
        if rssiDbm >= -55 {
            return L10n.text("Doskonały", en: "Excellent")
        } else if rssiDbm >= -67 {
            return L10n.text("Dobry", en: "Good")
        } else if rssiDbm >= -75 {
            return L10n.text("Średni", en: "Fair")
        }
        return L10n.text("Słaby", en: "Weak")
    }

    public func withPublicIP(_ ip: String?) -> WiFiStatusInfo {
        WiFiStatusInfo(
            isConnected: isConnected,
            interfaceName: interfaceName,
            ssid: ssid,
            rssiDbm: rssiDbm,
            noiseDbm: noiseDbm,
            transmitRateMbps: transmitRateMbps,
            channelNumber: channelNumber,
            localIPv4: localIPv4,
            publicIPv4: ip
        )
    }

    public static let disconnected = WiFiStatusInfo()
}
