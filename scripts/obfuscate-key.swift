// Читает ключ из stdin и печатает Swift-файл с обфусцированным ключом.
// Схема совпадает с APIKey.value: masked[i] = key[i] ^ salt[i] ^ (i*31 + 7).
import Foundation

guard let line = readLine(strippingNewline: true)?.trimmingCharacters(in: .whitespacesAndNewlines),
      !line.isEmpty else {
    FileHandle.standardError.write(Data("Пустой ключ.\n".utf8))
    exit(1)
}

let key = Array(line.utf8)
let salt = (0..<key.count).map { _ in UInt8.random(in: 0...255) }
let masked: [UInt8] = key.indices.map { key[$0] ^ salt[$0] ^ UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }

func format(_ bytes: [UInt8]) -> String {
    stride(from: 0, to: bytes.count, by: 16).map { start in
        "        " + bytes[start..<min(start + 16, bytes.count)]
            .map { String(format: "0x%02X", $0) }
            .joined(separator: ", ")
    }.joined(separator: ",\n")
}

print("""
// Сгенерировано scripts/set-api-key.command — не редактировать вручную.

enum ObfuscatedKey {
    static let masked: [UInt8] = [
\(format(masked))
    ]
    static let salt: [UInt8] = [
\(format(salt))
    ]
}
""")
