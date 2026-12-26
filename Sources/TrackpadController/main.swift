
import AppKit
import Foundation
import CoreGraphics
import Subsurface

enum GestureZone {
    case top
    case bottom
    case left
    case right
    case normal
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private let monitor = SubsurfaceMonitor()

    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var gestureTask: Task<Void, Never>?

    private var gesturesEnabled = true

    private var activeID: Int32?
    private var previous = CGPoint.zero
    private var activeZone: GestureZone = .normal
    private var accumulated: CGFloat = 0

    // MARK: Configuration

    private let edgeWidth: CGFloat = 0.15
    private let topHeight: CGFloat = 0.20
    private let bottomHeight: CGFloat = 0.20

    private let brightnessStep: CGFloat = 0.035
    private let seekStep: CGFloat = 0.08

    // Volume gesture state
    private var volumeStartY: CGFloat = 0
    private var volumeStartLevel = 0
    private var lastVolumeTarget = 0
    private let volumeSensitivity: CGFloat = 0.70

    // MARK: Application

    func applicationDidFinishLaunching(_ notification: Notification) {

        NSApp.setActivationPolicy(.accessory)

        setupMenuBar()

        monitor.start()

        gestureTask = Task { [weak self] in
            guard let self else { return }

            for await (device, contacts) in monitor.contacts() {

                guard gesturesEnabled else { continue }

                processContacts(
                    device: device,
                    contacts: contacts
                )
            }
        }

        print("Trackpad Controller running.")
    }

    // MARK: Menu Bar

    private func setupMenuBar() {

        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        statusItem.button?.title = "⌁"
        statusItem.button?.toolTip = "Trackpad Controller"

        rebuildMenu()
    }

    private func rebuildMenu() {

        let menu = NSMenu()

        let toggle = NSMenuItem(
            title: "Enable Gestures",
            action: #selector(toggleGestures(_:)),
            keyEquivalent: ""
        )

        toggle.target = self
        toggle.state = gesturesEnabled ? .on : .off

        menu.addItem(toggle)
        menu.addItem(.separator())

        let settings = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettings),
            keyEquivalent: ""
        )

        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())

        let quit = NSMenuItem(
            title: "Quit Trackpad Controller",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )

        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    @objc private func toggleGestures(_ sender: NSMenuItem) {

        gesturesEnabled.toggle()

        activeID = nil
        accumulated = 0

        rebuildMenu()

        print("Gestures: \(gesturesEnabled ? "ON" : "OFF")")
    }

    @objc private func openSettings() {

        if settingsWindow == nil {

            let window = NSWindow(
                contentRect: NSRect(
                    x: 0, y: 0,
                    width: 380, height: 210
                ),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )

            window.title = "Trackpad Controller"

            let label = NSTextField(
                labelWithString: """
                TRACKPAD CONTROLLER

                Global gesture monitoring: Active

                LEFT       Brightness
                RIGHT      Volume
                BOTTOM     Video seek
                TOP        Show Desktop
                """
            )

            label.frame = NSRect(
                x: 25, y: 35,
                width: 330, height: 150
            )

            window.contentView?.addSubview(label)
            window.center()

            settingsWindow = window
        }

        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func quitApp() {
        gestureTask?.cancel()
        NSApp.terminate(nil)
    }

    // MARK: Media Keys

    private func sendMediaKey(_ keyCode: Int32) {

        let downData = Int((keyCode << 16) | (0xA << 8))
        let upData = Int((keyCode << 16) | (0xB << 8))

        let down = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: 0xA00),
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: downData,
            data2: -1
        )

        let up = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: 0xB00),
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: upData,
            data2: -1
        )

        down?.cgEvent?.post(tap: .cghidEventTap)
        up?.cgEvent?.post(tap: .cghidEventTap)
    }

    // MARK: Keyboard Events

    private func sendKey(_ keyCode: CGKeyCode) {

        let down = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: true
        )

        let up = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: false
        )

        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }

    // MARK: Actions

    private func showDesktop() {
        // F11
        sendKey(103)
        print("SHOW DESKTOP")
    }

    private func playPause() {

        let bundleID = NSWorkspace.shared
            .frontmostApplication?
            .bundleIdentifier ?? ""

        switch bundleID {

        case "org.videolan.vlc":

            // VLC: Space toggles playback
            sendKey(49)
            print("PLAY / PAUSE → VLC")

        case "com.brave.Browser",
            "com.google.Chrome",
            "com.apple.Safari",
            "org.mozilla.firefox",
            "com.microsoft.edgemac",
            "com.operasoftware.Opera":

            // YouTube: K toggles playback
            sendKey(40)
            print("PLAY / PAUSE → BROWSER")

        default:

            print("PLAY / PAUSE: Unsupported app: \(bundleID)")
        }
    }

    private func seek(forward: Bool) {

        let bundleID = NSWorkspace.shared
            .frontmostApplication?
            .bundleIdentifier ?? ""

        if bundleID == "org.videolan.vlc" {

            // VLC: Left / Right arrow
            sendKey(forward ? 124 : 123)

            print(forward ? "VLC SEEK FORWARD" : "VLC SEEK BACKWARD")

        } else {

            let browserIDs: Set<String> = [
                "com.google.Chrome",
                "com.apple.Safari",
                "org.mozilla.firefox",
                "com.microsoft.edgemac",
                "com.brave.Browser",
                "com.operasoftware.Opera"
            ]

            if browserIDs.contains(bundleID) {

                // YouTube: L = forward, J = backward
                sendKey(forward ? 37 : 38)

                print(forward ? "YOUTUBE SEEK FORWARD" : "YOUTUBE SEEK BACKWARD")

            } else {
                print("SEEK: Unsupported application \(bundleID)")
            }
        }
    }

    // MARK: Brightness

    private func brightnessUp() {
        sendMediaKey(2)
        print("BRIGHTNESS UP")
    }

    private func brightnessDown() {
        sendMediaKey(3)
        print("BRIGHTNESS DOWN")
    }

    // MARK: Volume

    private func getSystemVolume() -> Int {

        let process = Process()
        process.executableURL = URL(
            fileURLWithPath: "/usr/bin/osascript"
        )

        process.arguments = [
            "-e",
            "output volume of (get volume settings)"
        ]

        let pipe = Pipe()
        process.standardOutput = pipe

        do {
            try process.run()

            let data = pipe.fileHandleForReading
                .readDataToEndOfFile()

            process.waitUntilExit()

            return Int(
                String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            ) ?? 50

        } catch {
            print("Volume read error: \(error)")
            return 50
        }
    }

    private func updateVolumeGesture(at y: CGFloat) {

        let movement = y - volumeStartY

        let change = Int(
            (movement * 100 * volumeSensitivity).rounded()
        )

        let target = max(
            0,
            min(100, volumeStartLevel + change)
        )

        let difference = target - lastVolumeTarget

        // Approximate native volume-key increment
        let steps = Int(
            (Double(abs(difference)) / 6.0).rounded()
        )

        guard steps > 0 else { return }

        let key: Int32 = difference > 0 ? 0 : 1

        for _ in 0..<steps {
            sendMediaKey(key)
            Thread.sleep(forTimeInterval: 0.025)
        }

        let appliedChange =
            steps * 6 * (difference > 0 ? 1 : -1)

        lastVolumeTarget = max(
            0,
            min(100, lastVolumeTarget + appliedChange)
        )

        print("VOLUME: \(lastVolumeTarget)%")
    }

    // MARK: Global Gesture Recognition

    private func processContacts(
        device: SubsurfaceDevice,
        contacts: [MTContact]
    ) {

        guard contacts.count == 1,
              let contact = contacts.first else {

            activeID = nil
            accumulated = 0
            return
        }

        let position = contact.normalizedVector.position

        let point = CGPoint(
            x: CGFloat(position.x),
            y: CGFloat(position.y)
        )

        let x = point.x
        let y = point.y
        let id = contact.id

        // New finger contact
        // New finger contact
        if activeID != id {

            activeID = id
            previous = point
            accumulated = 0

            if y >= 1.0 - topHeight {
                activeZone = .top
                showDesktop()
            } else if y < bottomHeight {
                activeZone = .bottom
                print("SEEK ZONE")
            } else if x < edgeWidth {
                activeZone = .left
                print("BRIGHTNESS ZONE")
            } else if x > 1.0 - edgeWidth {
                activeZone = .right
                volumeStartY = y
                volumeStartLevel = getSystemVolume()
                lastVolumeTarget = volumeStartLevel
                print("VOLUME START: \(volumeStartLevel)%")
            } else {
                activeZone = .normal
            }

            return
        }

        let dx = x - previous.x
        let dy = y - previous.y

        previous = point

        switch activeZone {

        case .bottom:

            accumulated += dx

            if accumulated >= seekStep {
                seek(forward: true)
                accumulated = 0

            } else if accumulated <= -seekStep {
                seek(forward: false)
                accumulated = 0
            }

        case .left:

            accumulated += dy

            while accumulated >= brightnessStep {
                brightnessUp()
                accumulated -= brightnessStep
            }

            while accumulated <= -brightnessStep {
                brightnessDown()
                accumulated += brightnessStep
            }

        case .right:
            updateVolumeGesture(at: y)

        case .top:
            break
        case .normal:
            break
    }
}

}
// MARK: Application Entry

let app = NSApplication.shared
let delegate = AppDelegate()

app.delegate = delegate
app.run()
