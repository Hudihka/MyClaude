import Foundation

/// Ключ API хранится в проекте не открытым текстом, а в виде двух массивов байт
/// (`ObfuscatedKey.masked` и `ObfuscatedKey.salt`, файл генерирует scripts/set-api-key.command).
/// Это защита от поиска строки `sk-ant-` в репозитории и в бинарнике, но не от
/// целенаправленного реверса: ключ должен иметь лимит трат и отзываться после проверки.
enum APIKey {
    static var value: String? {
        let masked = ObfuscatedKey.masked
        let salt = ObfuscatedKey.salt
        guard !masked.isEmpty, masked.count == salt.count else { return nil }
        let bytes: [UInt8] = masked.indices.map { masked[$0] ^ salt[$0] ^ UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }
        return String(bytes: bytes, encoding: .utf8)
    }
}
