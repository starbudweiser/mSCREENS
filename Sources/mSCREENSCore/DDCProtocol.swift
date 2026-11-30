import Foundation

/// Trames DDC/CI, telles qu'`IOAVService` les attend sur Apple Silicon (vérifié par `prototypes/ddc.swift`).
public enum VCP: UInt8, CaseIterable, Sendable {
    case brightness = 0x10, contrast = 0x12, input = 0x60, volume = 0x62
}

public enum DDCProtocol {
    public static let readLength = 11
    /// Réponse à une demande de capacités : en-tête, 32 octets de texte au plus, somme de contrôle.
    public static let capabilitiesLength = 38

    public static func readRequest(_ code: VCP) -> [UInt8] {
        // La somme d'une demande de lecture ne compte pas l'adresse source (comportement attendu par IOAVService).
        packet(opcode: 0x01, arguments: [code.rawValue], seed: 0x6E)
    }

    public static func writeRequest(_ code: VCP, value: Int) -> [UInt8] {
        let v = min(max(value, 0), 0xffff)
        return packet(opcode: 0x03, arguments: [code.rawValue, UInt8(v >> 8), UInt8(v & 255)], seed: 0x6E ^ 0x51)
    }

    public static func capabilitiesRequest(offset: Int) -> [UInt8] {
        packet(opcode: 0xF3, arguments: [UInt8(offset >> 8 & 255), UInt8(offset & 255)], seed: 0x6E ^ 0x51)
    }

    private static func packet(opcode: UInt8, arguments: [UInt8], seed: UInt8) -> [UInt8] {
        let body = [UInt8(0x80 | (arguments.count + 1)), opcode] + arguments
        return body + [body.reduce(seed, ^)]
    }

    /// Valeur courante et maximale d'une réponse de lecture ; nil si la trame est fausse ou concerne un autre code.
    public static func parseReply(_ reply: [UInt8], code: VCP) -> (current: Int, max: Int)? {
        guard reply.count == readLength, reply.dropLast().reduce(0x50, ^) == reply[10],
              reply[2] == 0x02, reply[3] == 0, reply[4] == code.rawValue else { return nil }
        return (Int(reply[8]) << 8 | Int(reply[9]), Int(reply[6]) << 8 | Int(reply[7]))
    }

    /// Le fragment de texte d'une réponse de capacités ; vide à la fin du texte.
    public static func parseCapabilities(_ reply: [UInt8], offset: Int) -> [UInt8]? {
        guard reply.count > 5, reply[2] == 0xE3, Int(reply[3]) << 8 | Int(reply[4]) == offset else { return nil }
        let length = Int(reply[1] & 0x7F)
        let end = 2 + length
        guard length >= 3, end < reply.count, reply[..<end].reduce(0x50, ^) == reply[end] else { return nil }
        return Array(reply[5 ..< end])
    }

    /// Valeurs annoncées pour un code dans le texte de capacités, par exemple `vcp(02 10 60(0F 11 13) 62)`.
    public static func supportedValues(of code: VCP, in capabilities: String) -> [Int] {
        guard let start = capabilities.range(of: "vcp(", options: .caseInsensitive) else { return [] }
        var depth = 1
        var token = ""
        var last: Int?
        var values: [Int] = []
        func flush() {
            // Des codes peuvent se suivre sans espace : ils se lisent par paires.
            var rest = Substring(token)
            while !rest.isEmpty {
                let pair = Int(rest.prefix(2), radix: 16)
                rest = rest.dropFirst(2)
                guard let pair else { continue }
                if depth == 1 { last = pair } else if depth == 2, last == Int(code.rawValue) { values.append(pair) }
            }
            token = ""
        }
        for character in capabilities[start.upperBound...] {
            if character.isHexDigit { token.append(character); continue }
            flush()
            if character == "(" { depth += 1 }
            if character == ")" { depth -= 1; if depth == 0 { break } }
        }
        return values
    }

    /// Noms des entrées vidéo (MCCS ; 0x13 et 0x1B désignent l'USB-C sur les écrans qui l'ajoutent).
    public static func inputNames(_ values: [Int]) -> [Int: String] {
        let base: [Int: (name: String, index: Int)] = [
            0x01: ("VGA", 1), 0x02: ("VGA", 2), 0x03: ("DVI", 1), 0x04: ("DVI", 2),
            0x0F: ("DisplayPort", 1), 0x10: ("DisplayPort", 2), 0x11: ("HDMI", 1), 0x12: ("HDMI", 2),
            0x13: ("USB-C", 1), 0x1B: ("USB-C", 2),
        ]
        // Une valeur répétée ne fait pas deux entrées du même type.
        let counts = Dictionary(Set(values).compactMap { base[$0]?.name }.map { ($0, 1) }, uniquingKeysWith: +)
        return Dictionary(values.map { value in
            guard let entry = base[value] else { return (value, String(format: "0x%02X", value)) }
            return (value, counts[entry.name] ?? 0 > 1 ? "\(entry.name) \(entry.index)" : entry.name)
        }, uniquingKeysWith: { a, _ in a })
    }
}

/// Identité d'un écran lue dans son EDID, pour rapprocher le canal DDC de l'écran CoreGraphics.
public struct EDIDIdentity: Equatable, Sendable {
    public var vendor: UInt32
    public var model: UInt32
    public var serial: UInt32

    public init(vendor: UInt32, model: UInt32, serial: UInt32) { self.vendor = vendor; self.model = model; self.serial = serial }

    public init?(_ edid: [UInt8]) {
        guard edid.count >= 128, edid[0] == 0, edid[1] == 0xFF else { return nil }
        vendor = UInt32(edid[8]) << 8 | UInt32(edid[9])
        model = UInt32(edid[11]) << 8 | UInt32(edid[10])
        serial = UInt32(edid[15]) << 24 | UInt32(edid[14]) << 16 | UInt32(edid[13]) << 8 | UInt32(edid[12])
    }

    /// Associe chaque écran à un canal : identité complète d'abord, puis fabricant et modèle ; un canal ne sert qu'une fois.
    public static func match(screens: [(id: String, identity: EDIDIdentity)], channels: [EDIDIdentity?]) -> [String: Int] {
        var result: [String: Int] = [:]
        var used = Set<Int>()
        for exact in [true, false] {
            for screen in screens where result[screen.id] == nil {
                let found = channels.indices.first { index in
                    guard !used.contains(index), let channel = channels[index],
                          channel.vendor == screen.identity.vendor, channel.model == screen.identity.model else { return false }
                    return !exact || channel.serial == screen.identity.serial
                }
                if let found { result[screen.id] = found; used.insert(found) }
            }
        }
        return result
    }
}
