import Foundation

struct SharedStorage: Sendable {
    private let group = "group.com.linhpq.FontBat"
    static let keyboardFile = "keyboard.json"

    private func location(_ file: String) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent(file)
    }

    struct Version: Equatable, Sendable {
        let inode: UInt64
        let modified: Date
        let size: UInt64
    }

    // Atomic file replacement changes the inode even when size and timestamp match.
    func version(_ file: String) -> Version? {
        guard let url = location(file),
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
            let inode = attributes[.systemFileNumber] as? NSNumber,
            let modified = attributes[.modificationDate] as? Date,
            let size = attributes[.size] as? NSNumber
        else { return nil }
        return Version(inode: inode.uint64Value, modified: modified, size: size.uint64Value)
    }

    func read<Value: Decodable>(_ file: String) -> Value? {
        guard let location = location(file), let data = try? Data(contentsOf: location) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    func remove(_ file: String) {
        if let location = location(file) { try? FileManager.default.removeItem(at: location) }
    }

    @discardableResult
    func publish<Value: Encodable>(_ value: Value, to file: String) throws -> Bool {
        guard let location = location(file) else { throw CocoaError(.fileNoSuchFile) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let bytes = try encoder.encode(value)
        if let existing = try? Data(contentsOf: location), existing == bytes { return false }
        try bytes.write(to: location, options: .atomic)
        return true
    }
}
