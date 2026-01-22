import Cocoa
import AppKit
import SwiftUI

class AppLocker: ObservableObject {
    static let shared = AppLocker()
    
    @Published var pendingApp: String?
    @Published var showAuthentication = false
    
    private var workspaceNotificationObserver: NSObjectProtocol?
    private var activationObserver: NSObjectProtocol?
    private var monitoringTimer: Timer?
    private let appListManager = AppListManager.shared
    private var authenticatedApps: Set<String> = []
    private var pendingAppLaunch: [String: Date] = [:]
    
    private init() {
        // Monitor for app launches
    }
    
    func startMonitoring() {
        // Monitor app launches
        let notificationCenter = NSWorkspace.shared.notificationCenter
        
        workspaceNotificationObserver = notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleIdentifier = app.bundleIdentifier else {
                return
            }
            
            // Check if this app is locked
            if self.appListManager.isAppLocked(bundleIdentifier) {
                // Check if app is already authenticated
                if !self.authenticatedApps.contains(bundleIdentifier) {
                    // Terminate the app immediately
                    app.forceTerminate()
                    
                    // Show authentication prompt
                    if !self.showAuthentication {
                        self.pendingApp = bundleIdentifier
                        self.showAuthentication = true
                    }
                }
            }
        }
        
        // Monitor for app activations (when app comes to foreground)
        activationObserver = notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleIdentifier = app.bundleIdentifier else {
                return
            }
            
            // Check if this app is locked and not authenticated
            if self.appListManager.isAppLocked(bundleIdentifier) {
                if !self.authenticatedApps.contains(bundleIdentifier) {
                    // Hide and terminate the app
                    app.hide()
                    app.forceTerminate()
                    
                    // Show authentication prompt if not already showing
                    if !self.showAuthentication {
                        self.pendingApp = bundleIdentifier
                        self.showAuthentication = true
                    }
                }
            }
        }
        
        // Periodic check to ensure locked apps stay terminated
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkRunningApps()
        }
    }
    
    private func checkRunningApps() {
        let runningApps = NSWorkspace.shared.runningApplications
        
        for app in runningApps {
            guard let bundleIdentifier = app.bundleIdentifier,
                  appListManager.isAppLocked(bundleIdentifier),
                  !authenticatedApps.contains(bundleIdentifier),
                  bundleIdentifier != "com.ghostlock.app" else {
                continue
            }
            
            // Force terminate locked apps that aren't authenticated
            app.forceTerminate()
            
            // Show authentication prompt if not already showing
            if !showAuthentication {
                pendingApp = bundleIdentifier
                showAuthentication = true
            }
        }
    }
    
    func stopMonitoring() {
        if let observer = workspaceNotificationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            workspaceNotificationObserver = nil
        }
        if let observer = activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            activationObserver = nil
        }
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }
    
    func handleAuthenticationSuccess() {
        guard let bundleIdentifier = pendingApp else { return }
        
        // Add to authenticated apps (temporary, until app closes)
        authenticatedApps.insert(bundleIdentifier)
        
        // Launch the app after successful authentication
        if let appPath = appListManager.installedApps.first(where: { $0.bundleIdentifier == bundleIdentifier })?.path {
            NSWorkspace.shared.open(URL(fileURLWithPath: appPath))
        }
        
        pendingApp = nil
        showAuthentication = false
        
        // Remove from authenticated list when app terminates
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.monitorAppTermination(bundleIdentifier: bundleIdentifier)
        }
    }
    
    private func monitorAppTermination(bundleIdentifier: String) {
        let notificationCenter = NSWorkspace.shared.notificationCenter
        var observer: NSObjectProtocol?
        
        observer = notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == bundleIdentifier else {
                return
            }
            
            // Remove from authenticated apps when it terminates
            self.authenticatedApps.remove(bundleIdentifier)
            
            if let obs = observer {
                notificationCenter.removeObserver(obs)
            }
        }
    }
    
    func handleAuthenticationFailure() {
        pendingApp = nil
        showAuthentication = false
    }
}

extension NSRunningApplication {
    func forceTerminate() {
        // Try graceful termination first
        if !terminate() {
            // Force kill if graceful termination fails
            kill()
        }
    }
}
