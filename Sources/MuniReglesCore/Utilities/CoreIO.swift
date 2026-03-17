import Foundation

public enum CoreIOError: Error, LocalizedError, Sendable {
    case readFailed(String)
    case decodeFailed(String)
    case encodeFailed(String)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .readFailed(let message), .decodeFailed(let message), .encodeFailed(let message), .writeFailed(let message):
            return message
        }
    }
}

public enum CoreIO {
    public static func readData(atPath path: String) throws -> Data {
        do {
            return try Data(contentsOf: URL(fileURLWithPath: path))
        } catch {
            throw CoreIOError.readFailed("Unable to read file at \(path): \(error.localizedDescription)")
        }
    }

    public static func decode<T: Decodable>(_ type: T.Type, fromPath path: String) throws -> T {
        let data = try readData(atPath: path)
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw CoreIOError.decodeFailed("Unable to decode \(T.self) at \(path): \(error.localizedDescription)")
        }
    }

    public static func encode<T: Encodable>(_ value: T) throws -> Data {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(value)
        } catch {
            throw CoreIOError.encodeFailed("Unable to encode \(T.self): \(error.localizedDescription)")
        }
    }

    public static func writeData(_ data: Data, toPath path: String) throws {
        do {
            let url = URL(fileURLWithPath: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            throw CoreIOError.writeFailed("Unable to write file at \(path): \(error.localizedDescription)")
        }
    }

    public static func writeJSON<T: Encodable>(_ value: T, toPath path: String) throws {
        let data = try encode(value)
        try writeData(data, toPath: path)
    }

    public static func isoTimestamp(_ date: Date = Date()) -> String {
        ISO8601DateFormatter().string(from: date)
    }
}
