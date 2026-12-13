import Foundation

public enum SMCSensorDecoder {
    public static func fourCC(_ string: String) -> UInt32 {
        let bytes = Array(string.utf8.prefix(4))
        guard bytes.count == 4 else { return 0 }
        return (UInt32(bytes[0]) << 24)
            | (UInt32(bytes[1]) << 16)
            | (UInt32(bytes[2]) << 8)
            | UInt32(bytes[3])
    }

    public static func fourCCString(_ value: UInt32) -> String {
        let bytes: [UInt8] = [
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF)
        ]
        return String(decoding: bytes, as: UTF8.self)
    }

    /// Decodes raw SMC payload bytes according to the SMC data type FourCC (`sp78`, `flt `, `fpe2`, `ui8 `, `ui16`, `ui32`).
    public static func decodeValue(dataType: UInt32, dataSize: Int, bytes: [UInt8]) -> Double? {
        guard dataSize > 0, bytes.count >= dataSize else { return nil }
        let typeName = fourCCString(dataType)

        switch typeName {
        case "sp78":
            guard dataSize >= 2 else { return nil }
            let raw = Int16(bitPattern: (UInt16(bytes[0]) << 8) | UInt16(bytes[1]))
            return Double(raw) / 256.0

        case "flt ":
            guard dataSize >= 4 else { return nil }
            let bits = UInt32(bytes[0])
                | (UInt32(bytes[1]) << 8)
                | (UInt32(bytes[2]) << 16)
                | (UInt32(bytes[3]) << 24)
            let value = Float(bitPattern: bits)
            guard value.isFinite else { return nil }
            return Double(value)

        case "fpe2":
            guard dataSize >= 2 else { return nil }
            let raw = (UInt16(bytes[0]) << 8) | UInt16(bytes[1])
            return Double(raw) / 4.0

        case "ui8 ":
            return Double(bytes[0])

        case "ui16":
            guard dataSize >= 2 else { return nil }
            let raw = (UInt16(bytes[0]) << 8) | UInt16(bytes[1])
            return Double(raw)

        case "ui32":
            guard dataSize >= 4 else { return nil }
            let raw = (UInt32(bytes[0]) << 24)
                | (UInt32(bytes[1]) << 16)
                | (UInt32(bytes[2]) << 8)
                | UInt32(bytes[3])
            return Double(raw)

        default:
            return nil
        }
    }

    public static func isPlausibleTemperature(_ celsius: Double) -> Bool {
        celsius.isFinite && celsius >= 5.0 && celsius <= 125.0
    }

    public static func isPlausibleFanRPM(_ rpm: Double) -> Bool {
        rpm.isFinite && rpm >= 0.0 && rpm <= 12_000.0
    }
}
