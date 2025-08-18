import SwiftUI
import AppKit
import Combine

@main
struct TimeTrackerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var timeTrackerManager = TimeTrackerManager()
    var reminderTimer: Timer?
    var cancellables = Set<AnyCancellable>()
    
    // Track when settings are open to prevent popover closure
    var isSettingsOpen = false
    var isConfirmationOpen = false
    
    // Instance variables for reminder UI components
    private var reminderTextField: NSTextField?
    private var reminderView: NSView?
    private var reminderPopover: NSPopover?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupPopover()
        setupReminderObserver()
    }
    
    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            // Use the black and white menu bar icon for better visibility
            if let menuBarIcon = NSImage(named: "MenuBarIcon")  {
                // Set the icon to a proper menu bar size (18x18 is standard)
                menuBarIcon.size = NSSize(width: 18, height: 18)
                button.image = menuBarIcon
            } else {
                // Fallback to system timer icon if custom icon not found
                button.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Pester")
            }
            button.toolTip = "Pester"
            button.action = #selector(togglePopover)
            button.target = self
            
            // Add right-click context menu
            let contextMenu = NSMenu()
            
            // Stop tracking option (only show when tracking)
            let stopItem = NSMenuItem(title: "Stop Tracking", action: #selector(stopTrackingFromMenu), keyEquivalent: "")
            stopItem.target = self
            stopItem.isHidden = !timeTrackerManager.isTracking
            contextMenu.addItem(stopItem)
            
            // End day option (only show when tracking)
            let endDayItem = NSMenuItem(title: "End Day", action: #selector(endDayFromMenu), keyEquivalent: "")
            endDayItem.target = self
            endDayItem.isHidden = !timeTrackerManager.isTracking
            contextMenu.addItem(endDayItem)
            
            contextMenu.addItem(NSMenuItem.separator())
            
            // Settings option
            let settingsItem = NSMenuItem(title: "Settings", action: #selector(openSettingsFromMenu), keyEquivalent: ",")
            settingsItem.target = self
            contextMenu.addItem(settingsItem)
            
            contextMenu.addItem(NSMenuItem.separator())
            
            // Quit option
            let quitItem = NSMenuItem(title: "Quit Pester", action: #selector(quitFromMenu), keyEquivalent: "q")
            quitItem.target = self
            contextMenu.addItem(quitItem)
            
            button.menu = contextMenu
        }
    }
    
    func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 650)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(
            rootView: MenuBarView(timeTrackerManager: timeTrackerManager)
        )
        
        // Customize popover appearance to fix arrow color
        if let popover = popover {
            // Use vibrantLight appearance for white background and white arrow
            popover.appearance = NSAppearance(named: .vibrantLight)
        }
        
        // Close popup when it loses focus
        popover?.delegate = self
    }
    
    func setupReminderObserver() {
        // Observe when reminder should show
        timeTrackerManager.$shouldShowReminderPrompt
            .sink { [weak self] shouldShow in
                if shouldShow {
                    self?.showStartupReminder()
                }
            }
            .store(in: &cancellables)
        
        // Observe when settings are opened/closed
        timeTrackerManager.$isSettingsOpen
            .sink { [weak self] isOpen in
                self?.isSettingsOpen = isOpen
            }
            .store(in: &cancellables)
        
        // Observe when confirmations are opened/closed
        timeTrackerManager.$isConfirmationOpen
            .sink { [weak self] isOpen in
                self?.isConfirmationOpen = isOpen
            }
            .store(in: &cancellables)
    }
    
    func showStartupReminder() {
        // Don't show reminder if main menu is open
        if (self.popover?.isShown == true) {
            return
        }
        
        createReminderView()
        if let button = self.statusItem?.button {
            showReminderPopover(relativeTo: button)
        }
        startReminderTimer()
    }
    
    func showReminderMenu() {
        // Don't show reminder if main menu is open or if reminders are blocked
        if (self.popover?.isShown == true) || timeTrackerManager.areRemindersBlocked() {
            return
        }
        
        createReminderView()
        if let button = self.statusItem?.button {
            showReminderPopover(relativeTo: button)
        }
        startReminderTimer()
    }
    
    func createReminderView() {
        // Create a custom view instead of a basic menu - more compact
        let reminderView = NSView(frame: NSRect(x: 0, y: 0, width: 250, height: 50))
        reminderView.wantsLayer = true
        reminderView.layer?.backgroundColor = NSColor.clear.cgColor
        reminderView.layer?.cornerRadius = 8
        reminderView.layer?.masksToBounds = true
        
        // Title label
        let titleLabel = NSTextField(labelWithString: "Time to check in!")
        titleLabel.font = NSFont.boldSystemFont(ofSize: 14)
        titleLabel.textColor = NSColor.labelColor
        titleLabel.frame = NSRect(x: 15, y: 105, width: 220, height: 18)
        titleLabel.alignment = .center
        reminderView.addSubview(titleLabel)
        
        // Text field and save button on same row
        let textField = NSTextField(frame: NSRect(x: 15, y: 50, width: 160, height: 28))
        textField.placeholderString = "What are you working on?"
        textField.font = NSFont.systemFont(ofSize: 13)
        textField.textColor = NSColor.labelColor
        textField.backgroundColor = NSColor.textBackgroundColor
        textField.isBordered = true
        textField.isBezeled = true
        textField.bezelStyle = .roundedBezel
        textField.refusesFirstResponder = true
        textField.target = self // For Enter key support
        textField.action = #selector(self.saveReminderResponse) // For Enter key support
        
        if let currentEntry = timeTrackerManager.currentEntry {
            textField.stringValue = currentEntry.description
        } else {
            textField.stringValue = timeTrackerManager.getLastTaskDescription()
        }
        reminderView.addSubview(textField)
        
        // Save button on same row as input field
        let saveButton = NSButton(frame: NSRect(x: 185, y: 50, width: 60, height: 28))
        saveButton.title = "Save"
        saveButton.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        saveButton.bezelStyle = .rounded
        saveButton.isBordered = true
        saveButton.controlSize = .large
        saveButton.target = self
        saveButton.action = #selector(self.saveReminderResponse)
        reminderView.addSubview(saveButton)
        
        // Store references as instance variables instead of associated objects
        self.reminderTextField = textField
        self.reminderView = reminderView
    }
    
    func showReminderPopover(relativeTo button: NSButton) {
        // Close any existing popover first
        if let existingPopover = reminderPopover {
            existingPopover.close()
        }
        
        // Create a popover to show the custom view - more compact
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 250, height: 140)
        popover.behavior = .transient
        popover.animates = true
        
        // Customize popover appearance for transparency
        popover.appearance = NSAppearance(named: .vibrantLight)
        
        if let reminderView = self.reminderView {
            popover.contentViewController = NSViewController()
            popover.contentViewController?.view = reminderView
        }
        
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        
        // Store popover reference
        self.reminderPopover = popover
    }
    
    func startReminderTimer() {
        // Only show countdown if there's an active timer
        guard timeTrackerManager.isTracking else { return }
        
        var secondsLeft = Int(timeTrackerManager.reminderAutoCloseSeconds)
        
        reminderTimer?.invalidate()
        reminderTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            
            secondsLeft -= 1
            
            // Safely update timer label
            DispatchQueue.main.async {
                // The timer label is no longer shown, so this block is effectively empty.
            }
            
            if secondsLeft <= 0 {
                timer.invalidate()
                DispatchQueue.main.async {
                    self.autoCloseReminder()
                }
            }
        }
    }
    
    @objc func saveReminderResponse() {
        if let textField = reminderTextField {
            timeTrackerManager.handleReminderResponse(newDescription: textField.stringValue)
        }
        closeReminderMenu()
    }
    
    func autoCloseReminder() {
        timeTrackerManager.dismissReminderPrompt()
        closeReminderMenu()
    }
    
    func closeReminderMenu() {
        reminderTimer?.invalidate()
        reminderTimer = nil
        
        // Close popover if it exists
        if let popover = reminderPopover {
            popover.close()
            reminderPopover = nil
        }
        
        // Clear stored references
        reminderTextField = nil
        reminderView = nil
        
        timeTrackerManager.dismissReminderPrompt()
    }
    
    @objc func togglePopover() {
        if let popover = popover {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                if let button = statusItem?.button {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
                }
            }
        }
    }
    
    // MARK: - Context Menu Actions
    
    @objc func stopTrackingFromMenu() {
        timeTrackerManager.stopTracking()
    }
    
    @objc func endDayFromMenu() {
        timeTrackerManager.stopForTheDay()
    }
    
    @objc func openSettingsFromMenu() {
        timeTrackerManager.isSettingsOpen = true
    }
    
    @objc func quitFromMenu() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - NSPopoverDelegate
extension AppDelegate: NSPopoverDelegate {
    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        return true
    }
    
    func popoverDidShow(_ notification: Notification) {
        // Add observer for when window loses focus
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidResignKey),
            name: NSWindow.didResignKeyNotification,
            object: nil
        )
    }
    
    func popoverDidClose(_ notification: Notification) {
        // Remove observer when popup closes
        NotificationCenter.default.removeObserver(
            self,
            name: NSWindow.didResignKeyNotification,
            object: nil
        )
    }
    
    @objc func windowDidResignKey(_ notification: Notification) {
        // Don't close popover if settings or confirmations are open
        if isSettingsOpen || isConfirmationOpen {
            return
        }
        
        // Close popup when window loses focus (but not for our own sheets)
        if let popover = popover, popover.isShown {
            popover.performClose(nil)
        }
    }
}
