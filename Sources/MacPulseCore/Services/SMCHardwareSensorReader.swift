import Foundation
import IOKit

struct SMCHardwareSnapshot: Sendable, Equatable {
    let sensors: [ThermalSensorReading]
    let fans: [FanReading]

    static let empty = SMCHardwareSnapshot(sensors: [], fans: [])
}

enum SMCHardwareSensorReader {
    private static let kernelIndexSMC: UInt32 = 2
    private static let cmdReadBytes: UInt8 = 5
    private static let cmdReadKeyInfo: UInt8 = 9

    private struct SMCVersion {
        var major: CChar = 0
        var minor: CChar = 0
        var build: CChar = 0
        var reserved: CChar = 0
        var release: UInt16 = 0
    }

    private struct SMCPLimitData {
        var version: UInt16 = 0
        var length: UInt16 = 0
        var cpuPLimit: UInt32 = 0
        var gpuPLimit: UInt32 = 0
        var memPLimit: UInt32 = 0
    }

    private struct SMCKeyInfoData {
        var dataSize: UInt32 = 0
        var dataType: UInt32 = 0
        var dataAttributes: UInt8 = 0
    }

    private struct SMCKeyData {
        var key: UInt32 = 0
        var vers = SMCVersion()
        var pLimitData = SMCPLimitData()
        var keyInfo = SMCKeyInfoData()
        var result: UInt8 = 0
        var status: UInt8 = 0
        var data8: UInt8 = 0
        var data32: UInt32 = 0
        var bytes: (
            UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8
        ) = (
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0
        )
    }

    private struct SensorGroupSpec {
        let id: String
        let category: ThermalSensorCategory
        let polishName: String
        let englishName: String
        let candidateKeys: [String]
    }

    private static let sensorSpecs: [SensorGroupSpec] = [
        SensorGroupSpec(
            id: "smc.cpu",
            category: .cpu,
            polishName: "Procesor (CPU)",
            englishName: "CPU Die",
            candidateKeys: ["Tp09", "Tp0T", "Tp01", "Tp05", "Tc0a", "Tc0b", "Te05", "TC0P", "TC0D", "TC0E", "TC0F"]
        ),
        SensorGroupSpec(
            id: "smc.gpu",
            category: .gpu,
            polishName: "Grafika (GPU)",
            englishName: "GPU Die",
            candidateKeys: ["Tg05", "Tg0D", "Tg0f", "Tg0j", "Tg0L", "Tg0T", "TG0P", "TG0D"]
        ),
        SensorGroupSpec(
            id: "smc.storage",
            category: .storage,
            polishName: "Dysk SSD (NAND)",
            englishName: "SSD (NAND)",
            candidateKeys: ["TH0a", "TH0b", "TH0x", "TH0A", "TH0B", "TH0P"]
        ),
        SensorGroupSpec(
            id: "smc.battery",
            category: .battery,
            polishName: "Bateria",
            englishName: "Battery",
            candidateKeys: ["TB0T", "TB1T", "TB2T"]
        ),
        SensorGroupSpec(
            id: "smc.enclosure",
            category: .system,
            polishName: "Obudowa / System",
            englishName: "Enclosure / System",
            candidateKeys: ["Ts0P", "Ts1P", "Ts0S", "TA0P", "Tp0P"]
        )
    ]

    static func readSnapshot(fallbackBatteryTemperature: Double?) -> SMCHardwareSnapshot {
        guard let matching = IOServiceMatching("AppleSMC") else {
            return fallbackSnapshot(batteryTemperature: fallbackBatteryTemperature)
        }

        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else {
            return fallbackSnapshot(batteryTemperature: fallbackBatteryTemperature)
        }
        defer { IOObjectRelease(service) }

        var connection: io_connect_t = 0
        let openResult = IOServiceOpen(service, mach_task_self_, 0, &connection)
        guard openResult == kIOReturnSuccess, connection != 0 else {
            return fallbackSnapshot(batteryTemperature: fallbackBatteryTemperature)
        }
        defer { IOServiceClose(connection) }

        var sensors: [ThermalSensorReading] = []
        for spec in sensorSpecs {
            var values: [Double] = []
            for key in spec.candidateKeys {
                if let value = readNumericKey(key, connection: connection),
                   SMCSensorDecoder.isPlausibleTemperature(value) {
                    values.append(value)
                }
            }
            if !values.isEmpty {
                let average = values.reduce(0, +) / Double(values.count)
                sensors.append(
                    ThermalSensorReading(
                        id: spec.id,
                        name: L10n.text(spec.polishName, en: spec.englishName),
                        category: spec.category,
                        temperatureCelsius: average
                    )
                )
            }
        }

        if !sensors.contains(where: { $0.category == .battery }),
           let batteryTemp = fallbackBatteryTemperature,
           SMCSensorDecoder.isPlausibleTemperature(batteryTemp) {
            sensors.append(
                ThermalSensorReading(
                    id: "battery.smart",
                    name: L10n.text("Bateria", en: "Battery"),
                    category: .battery,
                    temperatureCelsius: batteryTemp
                )
            )
        }

        let fans = readFans(connection: connection)
        return SMCHardwareSnapshot(sensors: sensors, fans: fans)
    }

    private static func fallbackSnapshot(batteryTemperature: Double?) -> SMCHardwareSnapshot {
        guard let batteryTemperature, SMCSensorDecoder.isPlausibleTemperature(batteryTemperature) else {
            return .empty
        }
        return SMCHardwareSnapshot(
            sensors: [
                ThermalSensorReading(
                    id: "battery.smart",
                    name: L10n.text("Bateria", en: "Battery"),
                    category: .battery,
                    temperatureCelsius: batteryTemperature
                )
            ],
            fans: []
        )
    }

    private static func readFans(connection: io_connect_t) -> [FanReading] {
        guard let rawCount = readNumericKey("FNum", connection: connection) else {
            return []
        }
        let fanCount = min(max(Int(rawCount.rounded()), 0), 8)
        guard fanCount > 0 else { return [] }

        var fans: [FanReading] = []
        fans.reserveCapacity(fanCount)

        for index in 0..<fanCount {
            guard let actual = readNumericKey("F\(index)Ac", connection: connection),
                  SMCSensorDecoder.isPlausibleFanRPM(actual) else {
                continue
            }
            let minRPM = readNumericKey("F\(index)Mn", connection: connection)
                .flatMap { SMCSensorDecoder.isPlausibleFanRPM($0) ? Int($0.rounded()) : nil }
            let maxRPM = readNumericKey("F\(index)Mx", connection: connection)
                .flatMap { SMCSensorDecoder.isPlausibleFanRPM($0) && $0 > 0 ? Int($0.rounded()) : nil }

            let fanName = fanCount == 1
                ? L10n.text("Wentylator", en: "Fan")
                : L10n.text("Wentylator \(index + 1)", en: "Fan \(index + 1)")

            fans.append(
                FanReading(
                    id: index,
                    name: fanName,
                    currentRPM: Int(actual.rounded()),
                    minRPM: minRPM,
                    maxRPM: maxRPM
                )
            )
        }

        return fans
    }

    private static func readNumericKey(_ key: String, connection: io_connect_t) -> Double? {
        let keyCode = SMCSensorDecoder.fourCC(key)
        guard keyCode != 0 else { return nil }

        var infoInput = SMCKeyData()
        infoInput.key = keyCode
        infoInput.data8 = cmdReadKeyInfo

        guard let infoOutput = callSMC(connection: connection, input: infoInput),
              infoOutput.keyInfo.dataSize > 0,
              infoOutput.keyInfo.dataSize <= 32 else {
            return nil
        }

        var readInput = SMCKeyData()
        readInput.key = keyCode
        readInput.keyInfo.dataSize = infoOutput.keyInfo.dataSize
        readInput.data8 = cmdReadBytes

        guard let readOutput = callSMC(connection: connection, input: readInput) else {
            return nil
        }

        let rawBytes: [UInt8] = withUnsafeBytes(of: readOutput.bytes) { Array($0) }
        return SMCSensorDecoder.decodeValue(
            dataType: infoOutput.keyInfo.dataType,
            dataSize: Int(infoOutput.keyInfo.dataSize),
            bytes: rawBytes
        )
    }

    private static func callSMC(connection: io_connect_t, input: SMCKeyData) -> SMCKeyData? {
        var inputStruct = input
        var outputStruct = SMCKeyData()
        var outputSize = MemoryLayout<SMCKeyData>.stride

        let result = IOConnectCallStructMethod(
            connection,
            kernelIndexSMC,
            &inputStruct,
            MemoryLayout<SMCKeyData>.stride,
            &outputStruct,
            &outputSize
        )

        guard result == kIOReturnSuccess, outputStruct.result == 0 else {
            return nil
        }
        return outputStruct
    }
}
