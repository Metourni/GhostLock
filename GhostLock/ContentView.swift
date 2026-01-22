import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appLocker: AppLocker
    @StateObject private var appListManager = AppListManager.shared
    @StateObject private var authManager = AuthenticationManager.shared
    @State private var searchText = ""
    @State private var showPasscodeSetup = false
    @State private var showPasscodeInput = false
    @State private var passcodeInput = ""
    @State private var passcodeConfirm = ""
    @State private var passcodeError = ""
    @State private var isSettingPasscode = false
    
    var filteredApps: [AppInfo] {
        if searchText.isEmpty {
            return appListManager.installedApps
        } else {
            return appListManager.installedApps.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search apps...", text: $searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                
                // App list
                List(filteredApps) { app in
                    AppRowView(app: app, isLocked: appListManager.isAppLocked(app.bundleIdentifier))
                        .onTapGesture {
                            appListManager.toggleLock(for: app.bundleIdentifier)
                        }
                }
                .listStyle(PlainListStyle())
            }
            .navigationTitle("GhostLock")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: {
                        if authManager.hasPasscode() {
                            showPasscodeInput = true
                        } else {
                            showPasscodeSetup = true
                        }
                    }) {
                        Image(systemName: "lock.shield")
                        Text("Settings")
                    }
                }
            }
        }
        .sheet(isPresented: $showPasscodeSetup) {
            PasscodeSetupView(
                isPresented: $showPasscodeSetup,
                onComplete: {
                    showPasscodeSetup = false
                }
            )
        }
        .sheet(isPresented: $showPasscodeInput) {
            PasscodeInputView(
                isPresented: $showPasscodeInput,
                onSuccess: {
                    showPasscodeInput = false
                }
            )
        }
        .sheet(isPresented: $appLocker.showAuthentication) {
            AuthenticationPromptView(
                isPresented: $appLocker.showAuthentication,
                appName: appListManager.installedApps.first(where: { $0.bundleIdentifier == appLocker.pendingApp })?.name ?? "Application",
                onSuccess: {
                    appLocker.handleAuthenticationSuccess()
                },
                onFailure: {
                    appLocker.handleAuthenticationFailure()
                }
            )
        }
        .onAppear {
            if !authManager.hasPasscode() {
                showPasscodeSetup = true
            }
        }
    }
}

struct AppRowView: View {
    let app: AppInfo
    let isLocked: Bool
    
    var body: some View {
        HStack {
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "app")
                    .frame(width: 32, height: 32)
                    .foregroundColor(.secondary)
            }
            
            Text(app.name)
                .font(.system(size: 14))
            
            Spacer()
            
            if isLocked {
                Image(systemName: "lock.fill")
                    .foregroundColor(.red)
            } else {
                Image(systemName: "lock.open")
                    .foregroundColor(.green)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PasscodeSetupView: View {
    @Binding var isPresented: Bool
    let onComplete: () -> Void
    @State private var passcode = ""
    @State private var confirmPasscode = ""
    @State private var errorMessage = ""
    @StateObject private var authManager = AuthenticationManager.shared
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Set Up Passcode")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Enter a passcode (minimum 4 characters)")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            SecureField("Passcode", text: $passcode)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 200)
            
            SecureField("Confirm Passcode", text: $confirmPasscode)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 200)
            
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            
            HStack(spacing: 20) {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Set Passcode") {
                    if passcode.count < 4 {
                        errorMessage = "Passcode must be at least 4 characters"
                    } else if passcode != confirmPasscode {
                        errorMessage = "Passcodes do not match"
                    } else if authManager.setPasscode(passcode) {
                        onComplete()
                    } else {
                        errorMessage = "Failed to save passcode"
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(passcode.isEmpty || confirmPasscode.isEmpty)
            }
        }
        .padding(40)
        .frame(width: 400, height: 300)
    }
}

struct PasscodeInputView: View {
    @Binding var isPresented: Bool
    let onSuccess: () -> Void
    @State private var passcode = ""
    @State private var errorMessage = ""
    @StateObject private var authManager = AuthenticationManager.shared
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Enter Passcode")
                .font(.title2)
                .fontWeight(.bold)
            
            SecureField("Passcode", text: $passcode)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 200)
                .onSubmit {
                    verifyPasscode()
                }
            
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            
            if authManager.isBiometricAvailable() {
                Button(action: {
                    authManager.authenticateWithBiometrics { success, error in
                        if success {
                            onSuccess()
                        } else {
                            errorMessage = error ?? "Authentication failed"
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: authManager.isTouchIDAvailable() ? "touchid" : "faceid")
                        Text(authManager.isTouchIDAvailable() ? "Use Touch ID" : "Use Face ID")
                    }
                }
            }
            
            HStack(spacing: 20) {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Verify") {
                    verifyPasscode()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(passcode.isEmpty)
            }
        }
        .padding(40)
        .frame(width: 400, height: 300)
    }
    
    private func verifyPasscode() {
        if authManager.authenticateWithPasscode(passcode) {
            onSuccess()
        } else {
            errorMessage = "Incorrect passcode"
            passcode = ""
        }
    }
}

struct AuthenticationPromptView: View {
    @Binding var isPresented: Bool
    let appName: String
    let onSuccess: () -> Void
    let onFailure: () -> Void
    @State private var passcode = ""
    @State private var errorMessage = ""
    @StateObject private var authManager = AuthenticationManager.shared
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("App Locked")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("\(appName) is locked. Please authenticate to continue.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            SecureField("Passcode", text: $passcode)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 200)
                .onSubmit {
                    verifyPasscode()
                }
            
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            
            if authManager.isBiometricAvailable() {
                Button(action: {
                    authManager.authenticateWithBiometrics(reason: "Unlock \(appName)") { success, error in
                        if success {
                            onSuccess()
                        } else {
                            errorMessage = error ?? "Authentication failed"
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: authManager.isTouchIDAvailable() ? "touchid" : "faceid")
                        Text(authManager.isTouchIDAvailable() ? "Use Touch ID" : "Use Face ID")
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
            }
            
            HStack(spacing: 20) {
                Button("Cancel") {
                    onFailure()
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Unlock") {
                    verifyPasscode()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(passcode.isEmpty)
            }
        }
        .padding(40)
        .frame(width: 450, height: 400)
    }
    
    private func verifyPasscode() {
        if authManager.authenticateWithPasscode(passcode) {
            onSuccess()
        } else {
            errorMessage = "Incorrect passcode"
            passcode = ""
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppLocker.shared)
}
