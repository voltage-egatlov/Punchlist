import AppKit
import Carbon.HIToolbox
import Combine
import SwiftUI

/// Menu bar icon + popover. No Dock icon (LSUIElement in Info.plist, and `.accessory` below).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = PunchStore()
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private var hotKey: HotKey?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "checklist", accessibilityDescription: "Punchlist")
            button.imagePosition = .imageLeading
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover.behavior = .transient
        // Give the popover its full size up front. Left to SwiftUI, it opens at a default size
        // and then grows upward to fit, pushing the top of the list off the screen.
        let hosting = NSHostingController(rootView: ContentView(store: store))
        hosting.sizingOptions = []
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: 380, height: 520)

        // Ready-to-do count next to the icon.
        store.$document
            .map(\.readyCount)
            .removeDuplicates()
            .sink { [weak self] count in
                self?.statusItem.button?.title = count > 0 ? " \(count)" : ""
            }
            .store(in: &cancellables)

        // ⌃⌥P from anywhere opens the list with the add field focused.
        hotKey = HotKey(keyCode: UInt32(kVK_ANSI_P), modifiers: UInt32(controlKey | optionKey)) { [weak self] in
            self?.showPopover(focusAdd: true)
        }
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover(focusAdd: true)
        }
    }

    private func showPopover(focusAdd: Bool) {
        guard let button = statusItem.button else { return }
        NSApp.activate()
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
        popover.contentViewController?.view.window?.makeKey()
        if focusAdd { store.focusRequest += 1 }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
