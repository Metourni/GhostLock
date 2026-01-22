# GhostLock - macOS App Locker

A macOS application that allows users to lock selected applications, requiring authentication (passcode or Touch ID) before access is granted.

## Features

- **App Selection**: Browse and select applications to lock from your installed apps
- **Immediate Locking**: Changes apply immediately - no restart required
- **Secure Authentication**: 
  - Passcode authentication (minimum 4 characters, stored securely in Keychain)
  - Touch ID / Face ID support (if available on your Mac)
- **Real-time Monitoring**: Automatically blocks locked apps when they're launched
- **Clean UI**: Modern SwiftUI interface with search functionality

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode 14.0 or later (for building)
- Swift 5.0 or later

## Building the Project

1. Open `GhostLock.xcodeproj` in Xcode
2. Select your development team in the Signing & Capabilities section
3. Build and run the project (⌘R)

## First-Time Setup

1. Launch GhostLock
2. You'll be prompted to set up a passcode (minimum 4 characters)
3. Once set, you can start locking applications

## Usage

### Locking Applications

1. Browse the list of installed applications
2. Use the search bar to find specific apps
3. Click on an app to toggle its lock status
   - 🔒 Red lock icon = App is locked
   - 🔓 Green unlock icon = App is unlocked

### Unlocking Locked Applications

When you try to launch a locked application:

1. The app launch will be blocked
2. An authentication prompt will appear
3. Authenticate using:
   - **Passcode**: Enter your passcode
   - **Touch ID / Face ID**: Click the biometric button (if available)
4. Upon successful authentication, the app will launch

### Changing Your Passcode

1. Click the "Settings" button (lock.shield icon) in the toolbar
2. Enter your current passcode
3. Set a new passcode

## Security

- **Passcode Storage**: All passcodes are encrypted and stored in the macOS Keychain
- **No Tracking**: The app does not track, monitor, or analyze your usage
- **Local Only**: All data is stored locally on your Mac
- **No Network Access**: The app does not require internet connectivity

## Architecture

The app is built with:

- **SwiftUI**: Modern declarative UI framework
- **AppKit**: For macOS-specific functionality
- **LocalAuthentication**: For Touch ID / Face ID support
- **Security Framework**: For Keychain access
- **NSWorkspace**: For monitoring app launches

### Key Components

- `AppDelegate.swift`: Main application entry point
- `ContentView.swift`: Main UI and user interface
- `AppLocker.swift`: Monitors and blocks app launches
- `AppListManager.swift`: Manages list of installed and locked apps
- `AuthenticationManager.swift`: Handles passcode and biometric authentication
- `SecurityManager.swift`: Manages secure Keychain storage

## Limitations

- The app requires appropriate system permissions to monitor and terminate other applications
- Some system-protected applications may not be lockable
- The app must remain running in the background to monitor app launches

## Troubleshooting

### Apps Not Being Blocked

1. Ensure GhostLock is running
2. Check that the app is actually in the locked list (red lock icon)
3. Try restarting GhostLock

### Touch ID Not Working

1. Ensure your Mac supports Touch ID or Face ID
2. Check System Settings > Touch ID / Face ID
3. Ensure biometric authentication is enabled for your user account

### Passcode Issues

1. If you forget your passcode, you'll need to reset the app's Keychain data
2. You can delete the app and reinstall to reset (this will clear all locked apps)

## Privacy

GhostLock is designed with privacy in mind:
- No data collection
- No analytics
- No network requests
- All data stored locally
- Open source code

## License

This project is provided as-is for educational and personal use.

## Support

For issues or questions, please refer to the project repository.
