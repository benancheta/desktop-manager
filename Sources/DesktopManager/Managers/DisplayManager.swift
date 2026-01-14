import Foundation
import CoreGraphics
import Cocoa

class DisplayManager: ObservableObject {
    static let shared = DisplayManager()

    @Published var displays: [DisplayInfo] = []

    private init() {
        refreshDisplays()
        setupDisplayChangeNotification()
    }

    func refreshDisplays() {
        var displayCount: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displayCount)

        var displayIDs = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        CGGetActiveDisplayList(displayCount, &displayIDs, &displayCount)

        displays = displayIDs.map { displayID in
            let bounds = CGDisplayBounds(displayID)
            return DisplayInfo(
                id: displayID,
                width: Int(CGDisplayPixelsWide(displayID)),
                height: Int(CGDisplayPixelsHigh(displayID)),
                originX: Int(bounds.origin.x),
                originY: Int(bounds.origin.y),
                isMain: CGDisplayIsMain(displayID) != 0
            )
        }
    }

    private func setupDisplayChangeNotification() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refreshDisplays()
        }
    }

    func getDisplay(for resolution: String) -> DisplayInfo? {
        displays.first { $0.matchKey == resolution }
    }

    func getCurrentDisplayResolutions() -> [String] {
        displays.map { $0.matchKey }
    }

    // Get the display that contains a given point
    func getDisplay(containing point: CGPoint) -> DisplayInfo? {
        for display in displays {
            let rect = CGRect(
                x: display.originX,
                y: display.originY,
                width: display.width,
                height: display.height
            )
            if rect.contains(point) {
                return display
            }
        }
        return nil
    }

    // Convert global coordinates to display-relative coordinates
    func globalToDisplayRelative(point: CGPoint, display: DisplayInfo) -> CGPoint {
        CGPoint(
            x: point.x - CGFloat(display.originX),
            y: point.y - CGFloat(display.originY)
        )
    }

    // Convert display-relative coordinates to global coordinates
    func displayRelativeToGlobal(point: CGPoint, display: DisplayInfo) -> CGPoint {
        CGPoint(
            x: point.x + CGFloat(display.originX),
            y: point.y + CGFloat(display.originY)
        )
    }
}
