import Foundation
import CryptoKit
import CommonCrypto

struct ArmoniaBackupPayload: Codable {
    let createdAt: Date
    let language: String
    let waterGlasses: Int
    let stepCount: Int
    let quoteFavorite: Bool
    let notes: [String]
}

struct EncryptedBackupContainer: Codable {
    let version: Int
    let saltBase64: String
    let nonceBase64: String
    let ciphertextBase64: String
    let tagBase64: String
}

enum BackupError: LocalizedError {
    case invalidPassword
    case keyDerivationFailed
    case corruptedFile

    var errorDescription: String? {
        switch self {
        case .invalidPassword:
            return "Nieprawidłowe hasło lub uszkodzony plik kopii."
        case .keyDerivationFailed:
            return "Nie udało się wyprowadzić klucza szyfrowania."
        case .corruptedFile:
            return "Plik kopii zapasowej jest niekompletny."
        }
    }
}

enum BackupService {
    static func encrypt(payload: ArmoniaBackupPayload, password: String) throws -> Data {
        let plainData = try JSONEncoder().encode(payload)

        var salt = Data(count: 16)
        let saltStatus = salt.withUnsafeMutableBytes { buf in
            SecRandomCopyBytes(kSecRandomDefault, 16, buf.baseAddress!)
        }
        guard saltStatus == errSecSuccess else { throw BackupError.keyDerivationFailed }

        let key = try deriveKey(password: password, salt: salt)
        let sealedBox = try AES.GCM.seal(plainData, using: key)

        let container = EncryptedBackupContainer(
            version: 1,
            saltBase64: salt.baseEncodedString(),
            nonceBase64: Data(sealedBox.nonce).baseEncodedString(),
            ciphertextBase64: sealedBox.ciphertext.baseEncodedString(),
            tagBase64: sealedBox.tag.baseEncodedString()
        )
        return try JSONEncoder().encode(container)
    }

    static func decrypt(data: Data, password: String) throws -> ArmoniaBackupPayload {
        let container = try JSONDecoder().decode(EncryptedBackupContainer.self, from: data)
        guard
            let salt = Data(baseEncoded: container.saltBase64),
            let nonceData = Data(baseEncoded: container.nonceBase64),
            let ciphertext = Data(baseEncoded: container.ciphertextBase64),
            let tag = Data(baseEncoded: container.tagBase64)
        else {
            throw BackupError.corruptedFile
        }

        let key = try deriveKey(password: password, salt: salt)
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)

        do {
            let plainData = try AES.GCM.open(sealedBox, using: key)
            return try JSONDecoder().decode(ArmoniaBackupPayload.self, from: plainData)
        } catch {
            throw BackupError.invalidPassword
        }
    }

    private static func deriveKey(password: String, salt: Data) throws -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8) else {
            throw BackupError.keyDerivationFailed
        }
        var derivedKey = Data(count: 32)
        let rounds: UInt32 = 100_000

        let status = derivedKey.withUnsafeMutableBytes { derivedPtr in
            salt.withUnsafeBytes { saltPtr in
                passwordData.withUnsafeBytes { passPtr in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passPtr.baseAddress?.assumingMemoryBound(to: Int8.self),
                        passwordData.count,
                        saltPtr.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        rounds,
                        derivedPtr.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        32
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw BackupError.keyDerivationFailed }
        return SymmetricKey(data: derivedKey)
    }
}
