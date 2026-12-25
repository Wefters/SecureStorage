import Foundation
import Security

/// Stores secrets as generic password items in the Keychain, never synced to other devices. They are readable
/// only while the device is unlocked, or with `availableInBackground` once it has been unlocked since it started.
final class SecureStoragePlugin: WefterPlugin {

    private let service = "dev.wefter.plugins.secure-storage"
    private let maxKeyLength = 255
    private let maxValueLength = 8192

    /// Adds or updates the Keychain item for `key`.
    // @WefterMethod
    func set(payload: [String: Any], callback: @escaping (Result<Any, Error>) -> Void) throws {
        guard let key = validatedKey(payload, callback) else { return }

        guard let value = payload["value"] as? String else {
            reject(callback, code: "VALUE_REQUIRED", message: "A string value is required.")
            return
        }

        if value.utf8.count > maxValueLength {
            reject(callback, code: "VALUE_TOO_LARGE", message: "Value must not exceed \(maxValueLength) bytes.")
            return
        }

        var query = baseQuery(forKey: key)
        let data = Data(value.utf8)
        let access = (payload["availableInBackground"] as? Bool).map {
            $0 ? kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly : kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        }
        var changes: [String: Any] = [kSecValueData as String: data]
        if let access { changes[kSecAttrAccessible as String] = access }
        let updateStatus = SecItemUpdate(query as CFDictionary, changes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            query[kSecValueData as String] = data
            query[kSecAttrAccessible as String] = access ?? kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(query as CFDictionary, nil)

            guard addStatus == errSecSuccess else {
                reject(callback, code: "WRITE_FAILED", message: "Could not write to Keychain (status \(addStatus)).")
                return
            }
        } else if updateStatus != errSecSuccess {
            reject(callback, code: "WRITE_FAILED", message: "Could not update Keychain item (status \(updateStatus)).")
            return
        }

        resolve(callback, data: ["success": true])
    }

    /// Reads the Keychain item for `key`; `null` when there is none. A locked phone is an error, not `null`, so the
    /// caller doesn't take a stored secret for a missing one.
    // @WefterMethod
    func get(payload: [String: Any], callback: @escaping (Result<Any, Error>) -> Void) throws {
        guard let key = validatedKey(payload, callback) else { return }

        var query = baseQuery(forKey: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecItemNotFound {
            resolve(callback, data: ["value": NSNull()])
            return
        }
        if status == errSecInteractionNotAllowed {
            reject(callback, code: "LOCKED", message: "The value can't be read while the phone is locked.")
            return
        }
        guard status == errSecSuccess, let data = item as? Data, let value = String(data: data, encoding: .utf8) else {
            reject(callback, code: "READ_FAILED", message: "Could not read from Keychain (status \(status)).")
            return
        }

        resolve(callback, data: ["value": value])
    }

    /// Deletes the Keychain item for `key`. A missing item is not an error.
    // @WefterMethod
    func remove(payload: [String: Any], callback: @escaping (Result<Any, Error>) -> Void) throws {
        guard let key = validatedKey(payload, callback) else { return }

        let status = SecItemDelete(baseQuery(forKey: key) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            reject(callback, code: "REMOVE_FAILED", message: "Could not remove Keychain item (status \(status)).")
            return
        }

        resolve(callback, data: ["success": true])
    }

    /// Keychain query that identifies the item for `key` in this plugin's service.
    private func baseQuery(forKey key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
    }

    /// The trimmed `key` from the payload, or `nil` after rejecting the call when it is missing, empty or too
    /// long.
    private func validatedKey(_ payload: [String: Any], _ callback: @escaping (Result<Any, Error>) -> Void) -> String? {
        guard let rawKey = payload["key"] as? String else {
            reject(callback, code: "KEY_REQUIRED", message: "A non-empty key is required.")
            return nil
        }

        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty {
            reject(callback, code: "KEY_REQUIRED", message: "A non-empty key is required.")
            return nil
        }
        if key.count > maxKeyLength {
            reject(callback, code: "KEY_TOO_LONG", message: "Key must not exceed \(maxKeyLength) characters.")
            return nil
        }
        return key
    }
}
