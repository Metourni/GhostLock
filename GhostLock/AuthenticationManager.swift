import Foundation
import LocalAuthentication

class AuthenticationManager: ObservableObject {
    static let shared = AuthenticationManager()
    
    @Published var isAuthenticated = false
    
    private let securityManager = SecurityManager.shared
    private let context = LAContext()
    
    private init() {}
    
    // Check if Touch ID is available
    func isTouchIDAvailable() -> Bool {
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        return canEvaluate && context.biometryType == .touchID
    }
    
    // Check if Face ID is available (for newer Macs)
    func isFaceIDAvailable() -> Bool {
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        return canEvaluate && context.biometryType == .faceID
    }
    
    // Check if any biometric authentication is available
    func isBiometricAvailable() -> Bool {
        return isTouchIDAvailable() || isFaceIDAvailable()
    }
    
    // Authenticate with biometrics
    func authenticateWithBiometrics(reason: String = "Authenticate to unlock the application", completion: @escaping (Bool, String?) -> Void) {
        guard isBiometricAvailable() else {
            completion(false, "Biometric authentication not available")
            return
        }
        
        let context = LAContext()
        context.localizedFallbackTitle = "Use Passcode"
        
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isAuthenticated = true
                    completion(true, nil)
                } else {
                    let errorMessage = error?.localizedDescription ?? "Authentication failed"
                    completion(false, errorMessage)
                }
            }
        }
    }
    
    // Authenticate with passcode
    func authenticateWithPasscode(_ passcode: String) -> Bool {
        let isValid = securityManager.verifyPasscode(passcode)
        if isValid {
            isAuthenticated = true
        }
        return isValid
    }
    
    // Reset authentication state
    func resetAuthentication() {
        isAuthenticated = false
    }
    
    // Check if passcode is set
    func hasPasscode() -> Bool {
        return securityManager.hasPasscode()
    }
    
    // Set passcode
    func setPasscode(_ passcode: String) -> Bool {
        guard passcode.count >= 4 else {
            return false
        }
        return securityManager.savePasscode(passcode)
    }
}
