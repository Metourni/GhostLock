import Foundation
import AppKit

struct AppInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let bundleIdentifier: String
    let path: String
    let icon: NSImage?
    
    init(bundleIdentifier: String, name: String, path: String) {
        self.id = bundleIdentifier
        self.bundleIdentifier = bundleIdentifier
        self.name = name
        self.path = path
        
        // Load app icon
        if let bundle = Bundle(identifier: bundleIdentifier) ?? Bundle(path: path) {
            if let iconFile = bundle.object(forInfoDictionaryKey: "CFBundleIconFile") as? String {
                let iconPath = bundle.path(forResource: iconFile.replacingOccurrences(of: ".icns", with: ""), ofType: "icns")
                if let iconPath = iconPath {
                    self.icon = NSImage(contentsOfFile: iconPath)
                } else {
                    self.icon = NSWorkspace.shared.icon(forFile: path)
                }
            } else {
                self.icon = NSWorkspace.shared.icon(forFile: path)
            }
        } else {
            self.icon = NSWorkspace.shared.icon(forFile: path)
        }
    }
}

class AppListManager: ObservableObject {
    static let shared = AppListManager()
    
    @Published var installedApps: [AppInfo] = []
    @Published var lockedApps: Set<String> = []
    
    private let lockedAppsKey = "com.ghostlock.lockedApps"
    
    private init() {
        loadLockedApps()
        loadInstalledApps()
    }
    
    // Load list of installed applications
    func loadInstalledApps() {
        var apps: [AppInfo] = []
        
        let fileManager = FileManager.default
        let applicationPaths = [
            "/Applications",
            "/System/Applications",
            fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path
        ]
        
        for appPath in applicationPaths {
            guard let contents = try? fileManager.contentsOfDirectory(atPath: appPath) else {
                continue
            }
            
            for item in contents {
                let fullPath = (appPath as NSString).appendingPathComponent(item)
                var isDirectory: ObjCBool = false
                
                guard fileManager.fileExists(atPath: fullPath, isDirectory: &isDirectory),
                      isDirectory.boolValue,
                      item.hasSuffix(".app") else {
                    continue
                }
                
                if let bundle = Bundle(path: fullPath),
                   let bundleIdentifier = bundle.bundleIdentifier,
                   let bundleName = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? bundle.object(forInfoDictionaryKey: "CFBundleExecutable") as? String {
                    
                    // Skip system apps and GhostLock itself
                    if bundleIdentifier.contains("com.apple") || bundleIdentifier == "com.ghostlock.app" {
                        continue
                    }
                    
                    let appInfo = AppInfo(
                        bundleIdentifier: bundleIdentifier,
                        name: bundleName,
                        path: fullPath
                    )
                    
                    apps.append(appInfo)
                }
            }
        }
        
        // Sort by name
        apps.sort { $0.name < $1.name }
        
        DispatchQueue.main.async {
            self.installedApps = apps
        }
    }
    
    // Load locked apps from UserDefaults
    func loadLockedApps() {
        if let array = UserDefaults.standard.array(forKey: lockedAppsKey) as? [String] {
            lockedApps = Set(array)
        }
    }
    
    // Save locked apps to UserDefaults
    func saveLockedApps() {
        UserDefaults.standard.set(Array(lockedApps), forKey: lockedAppsKey)
    }
    
    // Add app to locked list
    func lockApp(_ bundleIdentifier: String) {
        lockedApps.insert(bundleIdentifier)
        saveLockedApps()
    }
    
    // Remove app from locked list
    func unlockApp(_ bundleIdentifier: String) {
        lockedApps.remove(bundleIdentifier)
        saveLockedApps()
    }
    
    // Check if app is locked
    func isAppLocked(_ bundleIdentifier: String) -> Bool {
        return lockedApps.contains(bundleIdentifier)
    }
    
    // Toggle lock status
    func toggleLock(for bundleIdentifier: String) {
        if isAppLocked(bundleIdentifier) {
            unlockApp(bundleIdentifier)
        } else {
            lockApp(bundleIdentifier)
        }
    }
}
