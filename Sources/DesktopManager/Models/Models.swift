import Foundation
import CoreGraphics

// MARK: - Display Information

struct DisplayInfo: Identifiable, Hashable, Codable {
    let id: CGDirectDisplayID
    let width: Int
    let height: Int
    let originX: Int
    let originY: Int
    let isMain: Bool

    var resolution: String {
        "\(width)x\(height)"
    }

    var aspectRatio: String {
        let gcd = gcd(width, height)
        return "\(width/gcd):\(height/gcd)"
    }

    private func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }

    // For matching presets to current displays
    var matchKey: String {
        "\(width)x\(height)"
    }
}

// MARK: - App Configuration

struct AppConfiguration: Identifiable, Codable, Hashable {
    var id: UUID
    var appPath: String
    var appName: String
    var bundleIdentifier: String?

    // Window positioning
    var targetDisplayResolution: String // e.g., "2560x1440" to match against
    var windowX: Int
    var windowY: Int
    var windowWidth: Int
    var windowHeight: Int

    init(
        id: UUID = UUID(),
        appPath: String,
        appName: String,
        bundleIdentifier: String? = nil,
        targetDisplayResolution: String,
        windowX: Int = 0,
        windowY: Int = 0,
        windowWidth: Int = 800,
        windowHeight: Int = 600
    ) {
        self.id = id
        self.appPath = appPath
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.targetDisplayResolution = targetDisplayResolution
        self.windowX = windowX
        self.windowY = windowY
        self.windowWidth = windowWidth
        self.windowHeight = windowHeight
    }

    var windowFrame: CGRect {
        CGRect(x: windowX, y: windowY, width: windowWidth, height: windowHeight)
    }
}

// MARK: - Preset

struct Preset: Identifiable, Codable {
    var id: UUID
    var name: String
    var displayResolutions: [String] // Required display resolutions for this preset
    var apps: [AppConfiguration]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        displayResolutions: [String] = [],
        apps: [AppConfiguration] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.displayResolutions = displayResolutions
        self.apps = apps
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    mutating func addApp(_ app: AppConfiguration) {
        apps.append(app)
        updatedAt = Date()
    }

    mutating func removeApp(_ app: AppConfiguration) {
        apps.removeAll { $0.id == app.id }
        updatedAt = Date()
    }

    mutating func updateApp(_ app: AppConfiguration) {
        if let index = apps.firstIndex(where: { $0.id == app.id }) {
            apps[index] = app
            updatedAt = Date()
        }
    }
}

// MARK: - Window Info (for capture)

struct WindowInfo: Identifiable {
    let id: Int
    let processId: pid_t
    let name: String
    let appName: String
    let frame: CGRect
    let displayId: CGDirectDisplayID
}
