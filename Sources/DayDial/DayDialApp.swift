import SwiftUI
import AppKit

@main
struct DayDialApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var ticker = Ticker.shared

    var body: some Scene {
        MenuBarExtra {
            PanelView(ticker: ticker)
        } label: {
            MenuBarLabel(ticker: ticker)
        }
        .menuBarExtraStyle(.window)
    }
}

enum DefaultsKey {
    static let dayMode = "dayMode"
    static let glyphMode = "glyphMode"
    static let wakingStartMinutes = "wakingStartMinutes"
    static let wakingEndMinutes = "wakingEndMinutes"
    static let workStartMinutes = "workStartMinutes"
    static let workEndMinutes = "workEndMinutes"
    static let latitude = "latitude"
    static let longitude = "longitude"
    static let showSettingsSection = "showSettingsSection"
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // No Dock icon — this app lives entirely in the menu bar.
        NSApp.setActivationPolicy(.accessory)
        // Kick off the periodic update check (no-op under `swift run`).
        _ = UpdateChecker.shared
    }
}
