import AppKit
import IOKit
import mSCREENSCore

/// Canal DDC/CI d'un écran externe sur Apple Silicon (`IOAVService`, API privée, comme MonitorControl).
/// Toutes les lectures et écritures se font sur `DDCService.queue` : le bus est lent et n'accepte qu'un échange à la fois.
final class DDCChannel: @unchecked Sendable {
    private let service: CFTypeRef
    init(_ service: CFTypeRef) { self.service = service }

    @discardableResult
    private func send(_ packet: [UInt8]) -> Bool {
        guard let write = DDCService.api?.write else { return false }
        var packet = packet
        var ok = false
        // Deux envois : certains écrans ignorent le premier.
        for _ in 0 ..< 2 {
            usleep(10_000)
            ok = packet.withUnsafeMutableBytes { write(service, 0x37, 0x51, $0.baseAddress!, UInt32($0.count)) } == KERN_SUCCESS
        }
        return ok
    }

    private func receive(_ length: Int) -> [UInt8]? {
        guard let read = DDCService.api?.read else { return nil }
        var reply = [UInt8](repeating: 0, count: length)
        let result = reply.withUnsafeMutableBytes { read(service, 0x37, 0, $0.baseAddress!, UInt32($0.count)) }
        return result == KERN_SUCCESS ? reply : nil
    }

    func read(_ code: VCP, attempts: Int = 4) -> (current: Int, max: Int)? {
        for _ in 0 ..< attempts {
            if send(DDCProtocol.readRequest(code)) {
                usleep(50_000)
                if let reply = receive(DDCProtocol.readLength), let value = DDCProtocol.parseReply(reply, code: code) { return value }
            }
            usleep(40_000)
        }
        return nil
    }

    @discardableResult
    func write(_ code: VCP, value: Int) -> Bool { send(DDCProtocol.writeRequest(code, value: value)) }

    /// Texte de capacités, lu par fragments ; nil si l'écran ne le donne pas en entier.
    func capabilities() -> String? {
        var text: [UInt8] = []
        while text.count < 4096 {
            var fragment: [UInt8]?
            for _ in 0 ..< 4 where fragment == nil {
                if send(DDCProtocol.capabilitiesRequest(offset: text.count)) {
                    usleep(60_000)
                    fragment = receive(DDCProtocol.capabilitiesLength)
                        .flatMap { DDCProtocol.parseCapabilities($0, offset: text.count) }
                }
                if fragment == nil { usleep(40_000) }
            }
            guard let fragment else { return nil }
            if fragment.isEmpty { break }
            text += fragment
            if fragment.last == 0 { break }
        }
        return String(decoding: text.filter { $0 != 0 }, as: UTF8.self)
    }
}

enum DDCService {
    static let queue = DispatchQueue(label: "mSCREENS.ddc", qos: .userInitiated)

    typealias CreateFn = @convention(c) (CFAllocator?, io_service_t) -> Unmanaged<CFTypeRef>?
    typealias IOFn = @convention(c) (CFTypeRef, UInt32, UInt32, UnsafeMutableRawPointer, UInt32) -> IOReturn
    typealias EDIDFn = @convention(c) (CFTypeRef, UnsafeMutablePointer<Unmanaged<CFData>?>) -> IOReturn
    struct API: Sendable { var create: CreateFn; var write: IOFn; var read: IOFn; var edid: EDIDFn }

    /// nil si macOS ne fournit plus ces fonctions : tout passe alors en mode logiciel.
    static let api: API? = {
        let library = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
        func symbol<T>(_ name: String, _: T.Type) -> T? { dlsym(library, name).map { unsafeBitCast($0, to: T.self) } }
        guard let create = symbol("IOAVServiceCreateWithService", CreateFn.self),
              let write = symbol("IOAVServiceWriteI2C", IOFn.self),
              let read = symbol("IOAVServiceReadI2C", IOFn.self),
              let edid = symbol("IOAVServiceCopyEDID", EDIDFn.self) else { return nil }
        return API(create: create, write: write, read: read, edid: edid)
    }()

    /// Canaux des écrans externes, rapprochés des écrans par leur EDID. Clé : identifiant d'écran.
    static func channels(for screens: [(id: String, identity: EDIDIdentity)]) -> [String: DDCChannel] {
        guard let api else { return [:] }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("DCPAVServiceProxy"), &iterator) == KERN_SUCCESS
        else { return [:] }
        defer { IOObjectRelease(iterator) }
        var found: [(DDCChannel, EDIDIdentity?)] = []
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            let location = IORegistryEntryCreateCFProperty(entry, "Location" as CFString, nil, 0)?.takeRetainedValue() as? String
            guard location == "External", let service = api.create(nil, entry)?.takeRetainedValue() else { continue }
            var data: Unmanaged<CFData>?
            let identity = api.edid(service, &data) == KERN_SUCCESS
                ? (data?.takeRetainedValue() as Data?).flatMap { EDIDIdentity([UInt8]($0)) } : nil
            found.append((DDCChannel(service), identity))
        }
        let matches = EDIDIdentity.match(screens: screens, channels: found.map(\.1))
        return matches.mapValues { found[$0].0 }
    }
}
