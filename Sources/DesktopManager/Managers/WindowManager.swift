import Foundation
import Cocoa
import ApplicationServices

class WindowManager: ObservableObject {
    static let shared = WindowManager()

    @Published var hasAccessibilityPermission = false

    private init() {
        checkAccessibilityPermission()
    }

    // MARK: - Permission Handling

    func checkAccessibilityPermission() {
        hasAccessibilityPermission = AXIsProcessTrusted()
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
        // Check again after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.checkAccessibilityPermission()
        }
    }

    // MARK: - Launch Application

    func launchApp(at path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error = error {
                print("Failed to launch app at \(path): \(error)")
            }
        }
    }

    func launchAppAndWait(at path: String, completion: @escaping (NSRunningApplication?) -> Void) {
        let url = URL(fileURLWithPath: path)
        let config = NSWorkspace.OpenConfiguration()

        NSWorkspace.shared.openApplication(at: url, configuration: config) { app, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Failed to launch app: \(error)")
                    completion(nil)
                } else {
                    completion(app)
                }
            }
        }
    }

    // MARK: - Find Running Application

    func findRunningApp(bundleIdentifier: String) -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first {
            $0.bundleIdentifier == bundleIdentifier
        }
    }

    func findRunningApp(path: String) -> NSRunningApplication? {
        let url = URL(fileURLWithPath: path)
        return NSWorkspace.shared.runningApplications.first {
            $0.bundleURL == url
        }
    }

    // MARK: - Window Manipulation via Accessibility

    func getWindowsForApp(_ app: NSRunningApplication) -> [AXUIElement] {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

        guard result == .success, let windows = windowsRef as? [AXUIElement] else {
            return []
        }

        return windows
    }

    func getWindowFrame(_ window: AXUIElement) -> CGRect? {
        var positionRef: CFTypeRef?
        var sizeRef: CFTypeRef?

        let posResult = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionRef)
        let sizeResult = AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef)

        guard posResult == .success, sizeResult == .success else {
            return nil
        }

        var position = CGPoint.zero
        var size = CGSize.zero

        AXValueGetValue(positionRef as! AXValue, .cgPoint, &position)
        AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)

        return CGRect(origin: position, size: size)
    }

    func setWindowFrame(_ window: AXUIElement, frame: CGRect) -> Bool {
        var position = frame.origin
        var size = frame.size

        guard let positionValue = AXValueCreate(.cgPoint, &position),
              let sizeValue = AXValueCreate(.cgSize, &size) else {
            return false
        }

        // Set position first, then size
        let posResult = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        let sizeResult = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)

        // Sometimes we need to set position again after size change
        if posResult == .success || sizeResult == .success {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        }

        return posResult == .success || sizeResult == .success
    }

    func focusWindow(_ window: AXUIElement) {
        AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementSetAttributeValue(window, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
    }

    // MARK: - High-Level Operations

    func moveAppWindow(app: NSRunningApplication, to frame: CGRect) -> Bool {
        let windows = getWindowsForApp(app)
        guard let mainWindow = windows.first else {
            print("No windows found for app: \(app.localizedName ?? "Unknown")")
            return false
        }

        return setWindowFrame(mainWindow, frame: frame)
    }

    func launchAndPositionApp(config: AppConfiguration, displays: [DisplayInfo]) {
        // Find the target display
        guard let targetDisplay = displays.first(where: { $0.matchKey == config.targetDisplayResolution }) else {
            print("Target display \(config.targetDisplayResolution) not found")
            return
        }

        // Calculate absolute position based on display origin
        let absoluteFrame = CGRect(
            x: CGFloat(targetDisplay.originX + config.windowX),
            y: CGFloat(targetDisplay.originY + config.windowY),
            width: CGFloat(config.windowWidth),
            height: CGFloat(config.windowHeight)
        )

        // Check if app is already running
        if let runningApp = findRunningApp(path: config.appPath) {
            // App is running, just move the window
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                _ = self?.moveAppWindow(app: runningApp, to: absoluteFrame)
            }
        } else {
            // Launch app and then position
            launchAppAndWait(at: config.appPath) { [weak self] app in
                guard let app = app else { return }
                // Wait for window to appear
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    _ = self?.moveAppWindow(app: app, to: absoluteFrame)
                }
            }
        }
    }

    // MARK: - Capture Current Window Positions

    func captureWindowInfo(for app: NSRunningApplication) -> WindowInfo? {
        let windows = getWindowsForApp(app)
        guard let window = windows.first,
              let frame = getWindowFrame(window) else {
            return nil
        }

        // Determine which display this window is on
        let displayManager = DisplayManager.shared
        let displayId = displayManager.getDisplay(containing: frame.origin)?.id ?? CGMainDisplayID()

        return WindowInfo(
            id: Int(window.hashValue),
            processId: app.processIdentifier,
            name: app.localizedName ?? "Unknown",
            appName: app.localizedName ?? "Unknown",
            frame: frame,
            displayId: displayId
        )
    }

    func getAllVisibleWindows() -> [WindowInfo] {
        var windowInfos: [WindowInfo] = []

        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular else { continue }

            if let info = captureWindowInfo(for: app) {
                windowInfos.append(info)
            }
        }

        return windowInfos
    }
}
