import Foundation
import LocalAuthentication
import Security

enum KeychainService {
    private static let service = "com.sclarke.reform.openai"
    private static let account = "api-key"

    static func hasAPIKey() -> Bool {
        let context = LAContext()
        context.interactionNotAllowed = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching([
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnAttributes: true,
            kSecMatchLimit: kSecMatchLimitOne,
            kSecUseAuthenticationContext: context
        ] as CFDictionary, &item)
        return status == errSecSuccess || status == errSecInteractionNotAllowed
    }

    static func saveAPIKey(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        try deleteAPIKey()
        guard !trimmed.isEmpty else { return }

        var accessControlError: Unmanaged<CFError>?
        guard let accessControl = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            .userPresence,
            &accessControlError
        ) else {
            throw KeychainError(error: accessControlError?.takeRetainedValue())
        }

        let status = SecItemAdd([
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecAttrAccessControl: accessControl,
            kSecValueData: Data(trimmed.utf8)
        ] as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    static func loadAPIKey() throws -> String? {
        let context = LAContext()
        context.localizedReason = "Allow Reform to use the OpenAI API key."
        var item: CFTypeRef?
        let status = SecItemCopyMatching([
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
            kSecUseAuthenticationContext: context
        ] as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8) else {
            throw KeychainError(status: status)
        }
        return key
    }

    static func deleteAPIKey() throws {
        let status = SecItemDelete([
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ] as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError(status: status)
        }
    }
}

private struct KeychainError: LocalizedError {
    let message: String

    init(status: OSStatus) {
        message = SecCopyErrorMessageString(status, nil) as String? ?? "Keychain error \(status)"
    }

    init(error: CFError?) {
        message = error.map { CFErrorCopyDescription($0) as String } ?? "Unable to protect the Keychain item."
    }

    var errorDescription: String? {
        message
    }
}
