import Foundation
import Security

class SecurityManager {
    static let shared = SecurityManager()
    private let service = "com.ghostlock.app"
    private let account = "passcode"
    
    private init() {}
    
    // Save passcode to Keychain
    func savePasscode(_ passcode: String) -> Bool {
        guard passcode.count >= 4 else {
            return false
        }
        
        // Delete existing passcode first
        deletePasscode()
        
        let passcodeData = passcode.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: passcodeData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }
    
    // Retrieve passcode from Keychain
    func getPasscode() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecSuccess,
           let data = result as? Data,
           let passcode = String(data: data, encoding: .utf8) {
            return passcode
        }
        
        return nil
    }
    
    // Delete passcode from Keychain
    func deletePasscode() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        SecItemDelete(query as CFDictionary)
    }
    
    // Check if passcode is set
    func hasPasscode() -> Bool {
        return getPasscode() != nil
    }
    
    // Verify passcode
    func verifyPasscode(_ passcode: String) -> Bool {
        guard let storedPasscode = getPasscode() else {
            return false
        }
        return storedPasscode == passcode
    }
}
