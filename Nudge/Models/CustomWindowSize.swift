import CoreGraphics
import Cocoa

struct CustomWindowSize: Codable, Equatable {
    var width: CGFloat
    var height: CGFloat

    static let defaultSize = CustomWindowSize(width: 1280, height: 800)
    static let minimumWidth: CGFloat = 320
    static let minimumHeight: CGFloat = 240

    var isValid: Bool {
        width >= Self.minimumWidth && height >= Self.minimumHeight
    }

    /// Centered frame in AppKit coordinates, clamped to the screen visible area.
    static func centeredFrame(size: CGSize, on screen: NSScreen) -> CGRect {
        let visible = screen.visibleFrame
        let clampedWidth = min(max(size.width, minimumWidth), visible.width)
        let clampedHeight = min(max(size.height, minimumHeight), visible.height)
        let x = visible.minX + (visible.width - clampedWidth) / 2
        let y = visible.minY + (visible.height - clampedHeight) / 2
        return CGRect(x: x, y: y, width: clampedWidth, height: clampedHeight)
    }
}
