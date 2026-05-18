//
//  ClickExecutor.swift
//  leanring-buddy
//
//  Synthesizes real mouse click events at a given screen coordinate using
//  CoreGraphics CGEvent. Requires the Accessibility permission that the app
//  already requests via WindowPositionManager.
//
//  Usage:
//      ClickExecutor.performLeftClick(at: globalScreenPoint)
//
//  The coordinate must be in AppKit global screen coordinates (bottom-left
//  origin, matching NSEvent.mouseLocation / NSScreen.frame). CGEvent uses
//  a top-left origin, so this helper converts automatically.
//

import CoreGraphics
import AppKit

enum ClickExecutor {

    /// Performs a left mouse click (mouseDown + mouseUp) at the given AppKit
    /// global screen coordinate. The click is posted to the HID event stream
    /// so it reaches whatever app is under the cursor at that position.
    ///
    /// - Parameter appKitPoint: The click target in AppKit global coordinates
    ///   (bottom-left origin, as returned by NSEvent.mouseLocation).
    /// - Returns: `true` if both events were posted successfully, `false` otherwise.
    @discardableResult
    static func performLeftClick(at appKitPoint: CGPoint) -> Bool {
        // Convert AppKit (bottom-left origin) → CoreGraphics (top-left origin).
        // CGEvent uses the same coordinate space as CoreGraphics: (0,0) is the
        // top-left corner of the primary display.
        let cgPoint = convertAppKitToCGCoordinates(appKitPoint)

        print("🖱️ ClickExecutor: clicking at AppKit \(appKitPoint) → CG \(cgPoint)")

        // Create mouseDown event
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: cgPoint,
            mouseButton: .left
        ) else {
            print("⚠️ ClickExecutor: failed to create mouseDown event")
            return false
        }

        // Create mouseUp event
        guard let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: cgPoint,
            mouseButton: .left
        ) else {
            print("⚠️ ClickExecutor: failed to create mouseUp event")
            return false
        }

        // Post both events to the HID (hardware input device) stream.
        // .cghidEventTap ensures the click reaches the frontmost app under
        // the cursor, just as a real hardware click would.
        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)

        print("🖱️ ClickExecutor: click posted successfully")
        return true
    }

    /// Converts an AppKit global screen point (bottom-left origin) to a
    /// CoreGraphics screen point (top-left origin).
    ///
    /// macOS has two coordinate systems:
    /// - AppKit / NSEvent: origin at bottom-left of the primary screen
    /// - CoreGraphics / CGEvent: origin at top-left of the primary screen
    ///
    /// The primary screen's height is used as the flip axis. This works
    /// correctly for all screens in a multi-monitor setup because CGEvent
    /// uses the same global coordinate space — only the Y axis is flipped.
    private static func convertAppKitToCGCoordinates(_ appKitPoint: CGPoint) -> CGPoint {
        // The primary screen is always the one whose origin is (0, 0) in AppKit.
        // Its height gives us the Y-flip constant.
        guard let primaryScreen = NSScreen.screens.first(where: { $0.frame.origin == .zero })
                ?? NSScreen.screens.first else {
            // Fallback: use the main screen height
            let screenHeight = NSScreen.main?.frame.height ?? 0
            return CGPoint(x: appKitPoint.x, y: screenHeight - appKitPoint.y)
        }

        let primaryScreenHeight = primaryScreen.frame.height
        return CGPoint(x: appKitPoint.x, y: primaryScreenHeight - appKitPoint.y)
    }
}
