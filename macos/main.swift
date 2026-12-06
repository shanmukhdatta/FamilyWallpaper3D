import Cocoa
import WebKit

class KeyableWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var windows: [NSWindow] = []
    var webViews: [WKWebView] = []
    var statusItem: NSStatusItem?
    var interactiveMenuItem: NSMenuItem?
    var playPauseMenuItem: NSMenuItem?
    var isInteractive = false
    var isPlaying = true

    let htmlURL = URL(fileURLWithPath: "/Users/shanmukhdatta/FamilyWallpaper3D/index.html")
    let folderURL = URL(fileURLWithPath: "/Users/shanmukhdatta/FamilyWallpaper3D")

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        setupWallpaperWindows()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.title = "✦ 3D"
        let menu = NSMenu()

        playPauseMenuItem = NSMenuItem(title: "Pause Animation", action: #selector(togglePlayPause), keyEquivalent: "p")
        menu.addItem(playPauseMenuItem!)

        interactiveMenuItem = NSMenuItem(title: "Interactive Mode (Click Photos)", action: #selector(toggleInteractive), keyEquivalent: "i")
        menu.addItem(interactiveMenuItem!)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Reload Wallpaper", action: #selector(reloadWallpaper), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(title: "Preview in Browser (Interactive)", action: #selector(openInBrowser), keyEquivalent: "b"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Family 3D Wallpaper", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    func setupWallpaperWindows() {
        windows.forEach { $0.close() }
        windows.removeAll()
        webViews.removeAll()

        for screen in NSScreen.screens {
            let window = KeyableWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.setFrame(screen.frame, display: true)
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            window.ignoresMouseEvents = !isInteractive
            window.isOpaque = true
            window.backgroundColor = NSColor(red: 0.078, green: 0.063, blue: 0.110, alpha: 1.0)
            window.hasShadow = false

            let config = WKWebViewConfiguration()
            config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
            let webView = WKWebView(frame: NSRect(origin: .zero, size: screen.frame.size), configuration: config)
            webView.autoresizingMask = [.width, .height]
            webView.setValue(false, forKey: "drawsBackground")
            webView.loadFileURL(htmlURL, allowingReadAccessTo: folderURL)

            window.contentView = webView
            window.orderBack(nil)
            window.makeKeyAndOrderFront(nil)

            windows.append(window)
            webViews.append(webView)
        }
    }

    @objc func togglePlayPause() {
        isPlaying.toggle()
        playPauseMenuItem?.title = isPlaying ? "Pause Animation" : "Play Animation"
        for webView in webViews {
            webView.evaluateJavaScript("window.wallpaperAPI && window.wallpaperAPI.togglePlay();", completionHandler: nil)
        }
    }

    @objc func toggleInteractive() {
        isInteractive.toggle()
        interactiveMenuItem?.state = isInteractive ? .on : .off

        for (idx, window) in windows.enumerated() {
            window.ignoresMouseEvents = !isInteractive
            if isInteractive {
                window.level = .normal
                NSApp.activate(ignoringOtherApps: true)
                window.makeKeyAndOrderFront(nil)
                if idx < webViews.count {
                    window.makeFirstResponder(webViews[idx])
                    webViews[idx].evaluateJavaScript("window.wallpaperAPI && window.wallpaperAPI.setHudVisible(true);", completionHandler: nil)
                }
            } else {
                window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
                window.orderBack(nil)
                if idx < webViews.count {
                    webViews[idx].evaluateJavaScript("window.wallpaperAPI && window.wallpaperAPI.setHudVisible(false);", completionHandler: nil)
                }
            }
        }
    }

    @objc func screensChanged() {
        setupWallpaperWindows()
    }

    @objc func reloadWallpaper() {
        for webView in webViews {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: folderURL)
        }
    }

    @objc func openInBrowser() {
        NSWorkspace.shared.open(htmlURL)
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
