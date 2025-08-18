import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct MenuBarView: View {
    @ObservedObject var timeTrackerManager: TimeTrackerManager
    @State private var newTaskDescription = ""
    @State private var showingSettings = false
    @State private var showingQuitConfirmation = false
    
    // Debug mode flag - set to false to hide debug buttons
    private let isDebugMode = false
    
    var body: some View {
        VStack(spacing: 8) {
            // Header
            VStack(spacing: 4) {
                Text("Pester")
                    .font(.title3)
                    .fontWeight(.bold)
                
                if let currentEntry = timeTrackerManager.currentEntry {
                    Text("Currently tracking:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text(currentEntry.description)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                    
                    Text(formatNetElapsed(for: currentEntry))
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                } else {
                    Text("No active timer")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 6)
            
            // Task input section (above the buttons when not tracking)
            if !timeTrackerManager.isTracking {
                VStack(spacing: 6) {
                    TextField("What are you working on?", text: $newTaskDescription)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit {
                            startNewTask()
                        }
                        .help("Enter what you want to work on")
                }
                .padding(.horizontal, 12)
            }
            
            // Control buttons - consolidated into one row with consistent positioning
            HStack(spacing: 12) {
                // Left side: Stop/Start button (same position)
                if timeTrackerManager.isTracking {
                    Button(action: {
                        timeTrackerManager.stopTracking()
                    }) {
                        Image(systemName: "stop.fill")
                            .foregroundColor(.blue)
                            .font(.title2)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .help("Stop tracking current task")
                } else {
                    Button(action: {
                        startNewTask()
                    }) {
                        Image(systemName: "play.fill")
                            .foregroundColor(.white)
                            .font(.title2)
                            .frame(width: 32, height: 32)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(.blue)
                    .accentColor(.blue)
                    .help("Start tracking this task")
                }
                
                // Right side: End of day/Continue button (same position)
                if timeTrackerManager.isTracking {
                    Button(action: {
                        timeTrackerManager.stopForTheDay()
                    }) {
                        Image(systemName: "moon.fill")
                            .foregroundColor(.orange)
                            .font(.title2)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .help("Stop for the day and save all entries")
                } else if !timeTrackerManager.getLastTaskDescription().isEmpty {
                    Button(action: {
                        timeTrackerManager.continueLastTask()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.blue)
                            .font(.title2)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .help("Continue working on: \(timeTrackerManager.getLastTaskDescription())")
                }
            }
            .padding(.horizontal, 12)
            
            // Debug buttons (only show in debug mode)
            if isDebugMode {
                VStack(spacing: 4) {
                    Button("Test Reminder Prompt") {
                        timeTrackerManager.promptForReminder()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundColor(.orange)
                    
                    Button("Debug UserDefaults") {
                        timeTrackerManager.debugUserDefaults()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundColor(.red)
                }
                .padding(.horizontal, 12)
            }
            
            // Summary for selected date
            VStack(spacing: 4) {
                HStack {
                    Text("Total for \(formatDate(timeTrackerManager.selectedDate))")
                        .font(.subheadline)
                    Spacer()
                    Text(formatTimeInterval(timeTrackerManager.getTotalTimeForSelectedDate()))
                        .font(.subheadline)
                        .foregroundColor(.green)
                }
                
                HStack {
                    Text("This Week")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(formatTimeInterval(timeTrackerManager.getTotalTimeForWeek()))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 12)
            
            Divider()
            
            // Recent entries with day navigation
            VStack(alignment: .leading, spacing: 4) {
                // Day navigation header
                HStack {
                    Text("Time Entries")
                        .font(.subheadline)
                    
                    Spacer()
                    
                    // Day navigation controls
                    HStack(spacing: 8) {
                        Button(action: {
                            timeTrackerManager.goToPreviousDay()
                        }) {
                            Image(systemName: "chevron.left")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                        .disabled(timeTrackerManager.availableDates.firstIndex(of: timeTrackerManager.selectedDate) == 0)
                        .help("Previous day")
                        
                        Button(action: {
                            timeTrackerManager.goToToday()
                        }) {
                            Text(formatDate(timeTrackerManager.selectedDate))
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                        .buttonStyle(.plain)
                        .help("Go to today")
                        
                        Button(action: {
                            timeTrackerManager.goToNextDay()
                        }) {
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                        .disabled(timeTrackerManager.availableDates.firstIndex(of: timeTrackerManager.selectedDate) == timeTrackerManager.availableDates.count - 1)
                        .help("Next day")
                    }
                }
                .padding(.horizontal, 12)
                
                // Entries for selected date
                let entriesForDate = timeTrackerManager.getEntriesForSelectedDate()
                
                if !entriesForDate.isEmpty {
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(entriesForDate) { entry in
                                TimeEntryRow(entry: entry, onDelete: {
                                    timeTrackerManager.requestDeleteEntry(entry)
                                }, timeTrackerManager: timeTrackerManager, showContinueButton: !timeTrackerManager.isTracking && entry.id == entriesForDate.first?.id)
                            }
                        }
                        .padding(.horizontal, 12)
                    }
                    .frame(minHeight: 100, maxHeight: .infinity)
                } else {
                    Text("No entries for \(formatDate(timeTrackerManager.selectedDate))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                }
            }

            
            
            // Copy hint
            HStack {
                Spacer()
                Text("⌘+Click to copy")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 8)
                Spacer()
            }
            
            // Footer - settings, export, and quit buttons
            HStack {
                Button(action: {
                    showingSettings = true
                }) {
                    Image(systemName: "gearshape.fill")
                        .foregroundColor(.secondary)
                        .font(.title2)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .controlSize(.small)
                .help("Open settings")
                
                Menu {
                    Button("Selected Day") { handleCopy(scope: .day) }
                    Button("Selected Week") { handleCopy(scope: .week) }
                    Button("Selected Month") { handleCopy(scope: .month) }
                    Button("All Entries") { handleCopy(scope: .all) }
                } label: {
                    Image(systemName: "doc.on.doc")
                        .foregroundColor(.secondary)
                        .font(.title2)
                        .frame(width: 28, height: 28)
                }
                .menuIndicator(.hidden)
                .buttonStyle(.plain)
                .controlSize(.small)
                .help("Copy entries as CSV")
                
                Menu {
                    Button("Selected Day") { handleFile(scope: .day) }
                    Button("Selected Week") { handleFile(scope: .week) }
                    Button("Selected Month") { handleFile(scope: .month) }
                    Button("All Entries") { handleFile(scope: .all) }
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .foregroundColor(.secondary)
                        .font(.title2)
                        .frame(width: 28, height: 28)
                }
                .menuIndicator(.hidden)
                .buttonStyle(.plain)
                .controlSize(.small)
                .help("Export entries to CSV file…")
                
                Spacer()
                
                Button(action: {
                    showingQuitConfirmation = true
                }) {
                    Image(systemName: "power")
                        .foregroundColor(.secondary)
                        .font(.title2)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .controlSize(.small)
                .help("Quit Pester")
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(Color.gray.opacity(0.1))
        }
        .background(Color.white)
        .frame(width: 320)

        .alert("Clear All Data?", isPresented: $timeTrackerManager.showingClearConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Clear All", role: .destructive) {
                timeTrackerManager.clearAllData()
            }
        } message: {
            Text("This will permanently delete all your time entries and start a new day. This action cannot be undone.")
        }
        .alert("Delete Entry?", isPresented: $timeTrackerManager.showingDeleteEntryConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                timeTrackerManager.confirmDeleteEntry()
            }
        } message: {
            if let entry = timeTrackerManager.entryToDelete {
                Text("Are you sure you want to delete '\(entry.description)'? This action cannot be undone.")
            } else {
                Text("Are you sure you want to delete this entry? This action cannot be undone.")
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(timeTrackerManager: timeTrackerManager)
        }
        .onChange(of: showingSettings) { oldValue, newValue in
            timeTrackerManager.isSettingsOpen = newValue
        }
        .onChange(of: timeTrackerManager.showingClearConfirmation) { oldValue, newValue in
            timeTrackerManager.isConfirmationOpen = newValue
        }
        .onChange(of: timeTrackerManager.showingDeleteEntryConfirmation) { oldValue, newValue in
            timeTrackerManager.isConfirmationOpen = newValue
        }
        .onChange(of: showingQuitConfirmation) { oldValue, newValue in
            timeTrackerManager.isConfirmationOpen = newValue
        }
        .alert("Quit Pester?", isPresented: $showingQuitConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Quit", role: .destructive) {
                NSApplication.shared.terminate(nil)
            }
        } message: {
            Text("Are you sure you want to quit Pester?")
        }
    }
    
    private enum ExportScope { case day, week, month, all }

    private func startNewTask() {
        let description = newTaskDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty else { return }
        
        timeTrackerManager.startTracking(description: description)
        newTaskDescription = ""
    }
    
    private func handleCopy(scope: ExportScope) {
        let entries = entriesFor(scope: scope)
        guard !entries.isEmpty else { return }
        copyEntriesToClipboard(entries: entries)
    }

    private func handleFile(scope: ExportScope) {
        let entries = entriesFor(scope: scope)
        guard !entries.isEmpty else { return }
        exportEntriesToFile(entries: entries)
    }

    private func entriesFor(scope: ExportScope) -> [TimeEntry] {
        switch scope {
        case .day:
            return timeTrackerManager.getEntriesForSelectedDate()
        case .week:
            return entriesForSelectedWeek()
        case .month:
            return entriesForSelectedMonth()
        case .all:
            return allEntries()
        }
    }

    private func entriesForSelectedWeek() -> [TimeEntry] {
        let calendar = Calendar.current
        let interval = calendar.dateInterval(of: .weekOfYear, for: timeTrackerManager.selectedDate)
        let start = interval?.start ?? calendar.startOfDay(for: timeTrackerManager.selectedDate)
        let end = interval?.end ?? start
        let filtered = timeTrackerManager.timeEntries.filter { entry in
            entry.startTime >= start && entry.startTime < end
        }
        return filtered.sorted { $0.startTime > $1.startTime }
    }

    private func entriesForSelectedMonth() -> [TimeEntry] {
        let calendar = Calendar.current
        let interval = calendar.dateInterval(of: .month, for: timeTrackerManager.selectedDate)
        let start = interval?.start ?? calendar.startOfDay(for: timeTrackerManager.selectedDate)
        let end = interval?.end ?? start
        let filtered = timeTrackerManager.timeEntries.filter { entry in
            entry.startTime >= start && entry.startTime < end
        }
        return filtered.sorted { $0.startTime > $1.startTime }
    }

    private func allEntries() -> [TimeEntry] {
        return timeTrackerManager.timeEntries.sorted { $0.startTime > $1.startTime }
    }

    private func createCSV(from entries: [TimeEntry]) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        var csvContent = "Start Date,Start Time,End Date,End Time,Duration,Net Duration,Deducted (h),Description\n"

        let timeFormatter = DateFormatter()
        timeFormatter.dateStyle = .none
        timeFormatter.timeStyle = .short
        for entry in entries {
            let startDateStr = dateFormatter.string(from: entry.startTime)
            let startTimeStr = timeFormatter.string(from: entry.startTime)
            let endDateStr: String
            let endTimeStr: String
            if let end = entry.endTime {
                endDateStr = dateFormatter.string(from: end)
                endTimeStr = timeFormatter.string(from: end)
            } else {
                endDateStr = "Active"
                endTimeStr = "Active"
            }
            let durationStr = entry.formattedDuration
            let netDurationStr = entry.formattedNetDuration
            let deductedStr = String(format: "%.2f", entry.deductHours)
            let descriptionStr = entry.description.replacingOccurrences(of: "\"", with: "\"\"")
            csvContent += "\"\(startDateStr)\",\"\(startTimeStr)\",\"\(endDateStr)\",\"\(endTimeStr)\",\"\(durationStr)\",\"\(netDurationStr)\",\"\(deductedStr)\",\"\(descriptionStr)\"\n"
        }
        return csvContent
    }

    private func copyEntriesToClipboard(entries: [TimeEntry]) {
        let csvContent = createCSV(from: entries)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(csvContent, forType: .string)
    }

    private func exportEntriesToFile(entries: [TimeEntry]) {
        let csvContent = createCSV(from: entries)

        let savePanel = NSSavePanel()
        savePanel.title = "Export Entries"
        let fileNameFormatter = DateFormatter()
        fileNameFormatter.dateFormat = "yyyy_MM_dd_HHmmss"
        savePanel.nameFieldStringValue = "Pester_\(fileNameFormatter.string(from: Date())).csv"
        savePanel.allowedContentTypes = [UTType.commaSeparatedText]
        savePanel.isExtensionHidden = false
        savePanel.canCreateDirectories = true

        NSApplication.shared.activate(ignoringOtherApps: true)
        let response = savePanel.runModal()
        if response == .OK, let url = savePanel.url {
            do {
                try csvContent.data(using: .utf8)?.write(to: url, options: .atomic)
            } catch {
                #if DEBUG
                print("Export failed: \(error)")
                #endif
            }
        }
    }

    // removed selectedRange: per-entry dates are now included in CSV
    
    private func formatElapsedTime(_ startTime: Date) -> String {
        let elapsed = Date().timeIntervalSince(startTime)
        let hours = Int(elapsed) / 3600
        let minutes = Int(elapsed) % 3600 / 60
        let seconds = Int(elapsed) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    private func formatNetElapsed(for entry: TimeEntry) -> String {
        let rawElapsed = Date().timeIntervalSince(entry.startTime)
        let netElapsed = max(0, rawElapsed - (entry.deductHours * 3600))
        let hours = Int(netElapsed) / 3600
        let minutes = Int(netElapsed) % 3600 / 60
        let seconds = Int(netElapsed) % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
    
    private func formatTimeInterval(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = Int(interval) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

struct SettingsView: View {
    @ObservedObject var timeTrackerManager: TimeTrackerManager
    @Environment(\.dismiss) private var dismiss
    
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }
    private var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TabView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Reminder Settings")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Toggle("Enable reminders", isOn: $timeTrackerManager.remindersEnabled)
                        .toggleStyle(.switch)
                    
                    if timeTrackerManager.remindersEnabled {
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Check-in Interval")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                HStack(spacing: 12) {
                                    Text("Every:")
                                        .foregroundColor(.secondary)
                                    TextField("Minutes", text: $timeTrackerManager.reminderIntervalText)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 80)
                                        .onChange(of: timeTrackerManager.reminderIntervalText) { oldValue, newValue in
                                            if let newInterval = Double(newValue), newInterval > 0 {
                                                timeTrackerManager.reminderInterval = newInterval
                                            }
                                        }
                                    Text("minutes")
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Auto-Close Timer")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                HStack(spacing: 12) {
                                    Text("Close after:")
                                        .foregroundColor(.secondary)
                                    TextField("Seconds", text: $timeTrackerManager.reminderAutoCloseSecondsText)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 80)
                                        .onChange(of: timeTrackerManager.reminderAutoCloseSecondsText) { oldValue, newValue in
                                            if let newSeconds = Double(newValue), newSeconds > 0 {
                                                timeTrackerManager.reminderAutoCloseSeconds = newSeconds
                                            }
                                        }
                                    Text("seconds")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.leading, 20)
                    }
                }
                .padding()
                .tabItem {
                    Label("Reminders", systemImage: "bell.badge.fill")
                }
                
                VStack(alignment: .leading, spacing: 16) {
                    Text("Timer Settings")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Timer Rounding")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            HStack(spacing: 12) {
                                Text("Round to:")
                                    .foregroundColor(.secondary)
                                TextField("Minutes", value: $timeTrackerManager.timerRoundingMinutes, format: .number)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 80)
                                Text("minutes")
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Auto-Save Interval")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            HStack(spacing: 12) {
                                Text("Save every:")
                                    .foregroundColor(.secondary)
                                TextField("Seconds", value: $timeTrackerManager.progressiveSaveInterval, format: .number)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 80)
                                Text("seconds")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Data Management")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Button(action: {
                            timeTrackerManager.requestClearAllData()
                            dismiss() // Close settings to show confirmation
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "trash.fill")
                                    .foregroundColor(.red)
                                    .font(.title3)
                                Text("Clear All Time Entries")
                                    .foregroundColor(.red)
                                    .fontWeight(.medium)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        .help("Clear all time entries and start fresh")

                        Button(action: {
                            timeTrackerManager.fillTodayWithExampleEntries()
                            dismiss()
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .foregroundColor(.blue)
                                    .font(.title3)
                                Text("Fill Today with Demo Entries")
                                    .foregroundColor(.blue)
                                    .fontWeight(.medium)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        .help("Populate today with example entries for screenshots")
                    }
                }
                .padding()
                .tabItem {
                    Label("Timer", systemImage: "timer")
                }
                
                VStack(alignment: .leading, spacing: 16) {
                    Text("About Pester")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pester - Time Tracking App")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("A simple but persistent time tracking app that helps you stay on top of your tasks.")
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Copyright © 2024 Tully Clark")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Button(action: {
                                if let url = URL(string: "mailto:contact@tullyclark.com.au") {
                                    NSWorkspace.shared.open(url)
                                }
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "envelope.fill")
                                        .foregroundColor(.blue)
                                    Text("contact@tullyclark.com.au")
                                        .foregroundColor(.blue)
                                        .underline()
                                }
                            }
                            .buttonStyle(.plain)
                            .help("Send us an email")
                        }
                        
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Version \(appVersion) (\(appBuild))")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Text("Built with SwiftUI for macOS")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .tabItem {
                    Label("Help", systemImage: "questionmark.circle.fill")
                }
            }
            
        }
        .padding()
        .frame(width: 450)
        
        // Bottom button bar - positioned outside the TabView
        VStack(spacing: 0) {
            Divider()
            
            HStack {
                Spacer()
                
                HStack(spacing: 16) {
                    Button("Cancel") {
                        timeTrackerManager.isSettingsOpen = false
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    
                    Button("Save") {
                        timeTrackerManager.updateSettings()
                        timeTrackerManager.isSettingsOpen = false
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(Color(NSColor.controlBackgroundColor))
        }
    }
}

struct TimeEntryRow: View {
    let entry: TimeEntry
    let onDelete: () -> Void
    @ObservedObject var timeTrackerManager: TimeTrackerManager
    var showContinueButton: Bool = false
    
    @State private var showingStartTimePicker = false
    @State private var showingEndTimePicker = false
    @State private var showingDescriptionEditor = false
    @State private var showingDeductEditor = false
    @State private var selectedStartTime = Date()
    @State private var selectedEndTime = Date()
    @State private var editedDescription = ""
    @State private var editedDeductHours: Double = 0.0
    @State private var showingCopyFeedback = false
    @State private var copyFeedbackText = ""
    @State private var copyFeedbackPosition: CGPoint = .zero
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.description)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                    .onTapGesture {
                        // Check if Command key is held
                        if NSEvent.modifierFlags.contains(.command) {
                            // Copy action
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(entry.description, forType: .string)
                            showCopyFeedback("Copied!", at: CGPoint(x: 0, y: 0))
                        } else {
                            // Edit action
                            editedDescription = entry.description
                            showingDescriptionEditor = true
                        }
                    }
                .popover(isPresented: $showingDescriptionEditor) {
                    VStack(spacing: 16) {
                        Text("Edit Task Description")
                            .font(.headline)
                        
                        TextField("Task description", text: $editedDescription)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                            .onSubmit {
                                if !editedDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    timeTrackerManager.editEntryDescription(entryId: entry.id, newDescription: editedDescription)
                                    showingDescriptionEditor = false
                                }
                            }
                        
                        HStack(spacing: 12) {
                            Button("Cancel") {
                                showingDescriptionEditor = false
                            }
                            .buttonStyle(.bordered)
                            
                            Button("Save") {
                                timeTrackerManager.editEntryDescription(entryId: entry.id, newDescription: editedDescription)
                                showingDescriptionEditor = false
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(editedDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .padding()
                    .frame(width: 250)
                }
                
                HStack {
                    Text(entry.formattedStartTime)
                        .font(.caption)
                        .foregroundColor(.primary)
                        .onTapGesture {
                            // Check if Command key is held
                            if NSEvent.modifierFlags.contains(.command) {
                                // Copy action
                                let formatter = DateFormatter()
                                formatter.dateFormat = "HH:mm"
                                let timeString = formatter.string(from: entry.startTime)
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(timeString, forType: .string)
                                showCopyFeedback("Copied!", at: CGPoint(x: 0, y: 0))
                            } else {
                                // Edit action
                                selectedStartTime = entry.startTime
                                showingStartTimePicker = true
                            }
                        }
                    .popover(isPresented: $showingStartTimePicker) {
                        VStack(spacing: 16) {
                            Text("Edit Start Time")
                                .font(.headline)
                            
                            DatePicker("Start Time", selection: $selectedStartTime, displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.compact)
                                .onSubmit {
                                    timeTrackerManager.editEntryTime(entryId: entry.id, newStartTime: selectedStartTime)
                                    showingStartTimePicker = false
                                }
                            
                            HStack(spacing: 12) {
                                Button("Cancel") {
                                    showingStartTimePicker = false
                                }
                                .buttonStyle(.bordered)
                                
                                Button("Save") {
                                    timeTrackerManager.editEntryTime(entryId: entry.id, newStartTime: selectedStartTime)
                                    showingStartTimePicker = false
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding()
                        .frame(width: 250)
                    }
                    
                    Text("→")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(entry.formattedEndTime)
                        .font(.caption)
                        .foregroundColor(.primary)
                        .onTapGesture {
                            // Check if Command key is held
                            if NSEvent.modifierFlags.contains(.command) {
                                // Copy action
                                if let endTime = entry.endTime {
                                    let formatter = DateFormatter()
                                    formatter.dateFormat = "HH:mm"
                                    let timeString = formatter.string(from: endTime)
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(timeString, forType: .string)
                                    showCopyFeedback("Copied!", at: CGPoint(x: 0, y: 0))
                                }
                            } else {
                                // Edit action
                                selectedEndTime = entry.endTime ?? Date()
                                showingEndTimePicker = true
                            }
                        }
                    .popover(isPresented: $showingEndTimePicker) {
                        VStack(spacing: 16) {
                            Text("Edit End Time")
                                .font(.headline)
                            
                            DatePicker("End Time", selection: $selectedEndTime, displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.compact)
                                .onSubmit {
                                    timeTrackerManager.editEntryTime(entryId: entry.id, newEndTime: selectedEndTime)
                                    showingEndTimePicker = false
                                }
                            
                            HStack(spacing: 12) {
                                Button("Cancel") {
                                    showingEndTimePicker = false
                                }
                                .buttonStyle(.bordered)
                                
                                Button("Save") {
                                    timeTrackerManager.editEntryTime(entryId: entry.id, newEndTime: selectedEndTime)
                                    showingEndTimePicker = false
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding()
                        .frame(width: 250)
                    }
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                                                           Text ("-\(String(format: "%.2f", entry.deductHours))")
                        .font(.caption)
                        .foregroundColor(.primary)
                        .onTapGesture {
                            // Check if Command key is held
                            if NSEvent.modifierFlags.contains(.command) {
                                // Copy action
                                let deductText = String(format: "%.2f", entry.deductHours)
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(deductText, forType: .string)
                                showCopyFeedback("Copied!", at: CGPoint(x: 0, y: 0))
                            } else {
                                // Edit action
                                editedDeductHours = entry.deductHours
                                showingDeductEditor = true
                            }
                        }
                        .help("Click to edit, ⌘+Click to copy")
                        .popover(isPresented: $showingDeductEditor) {
                            VStack(spacing: 16) {
                                Text("Edit Deduct Hours")
                                    .font(.headline)
                                
                                HStack {
                                    Text("Deduct:")
                                    TextField("0.00", value: $editedDeductHours, format: .number)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 80)
                                        .onSubmit {
                                            timeTrackerManager.updateEntryDeductHours(entryId: entry.id, deductHours: editedDeductHours)
                                            showingDeductEditor = false
                                        }
                                    Text("hours")
                                        .foregroundColor(.secondary)
                                }
                                
                                HStack(spacing: 12) {
                                    Button("Cancel") {
                                        showingDeductEditor = false
                                    }
                                    .buttonStyle(.bordered)
                                    
                                    Button("Save") {
                                        timeTrackerManager.updateEntryDeductHours(entryId: entry.id, deductHours: editedDeductHours)
                                        showingDeductEditor = false
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                            }
                            .padding()
                            .frame(width: 250)
                        }
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(entry.formattedNetDuration)
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                if showContinueButton {
                    Button(action: {
                        timeTrackerManager.continueFromEntry(entry)
                    }) {
                        Image(systemName: "play.fill")
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(.plain)
                    .help("Continue this task")
                }

                if !entry.isActive {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                    .buttonStyle(.plain)
                    .help("Delete this entry")
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 8)
        .background(
            Group {
                if entry.isActive {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.blue.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                        )
                }
            }
        )
        .overlay(
            // Animated copy feedback text
            Group {
                if showingCopyFeedback {
                    Text(copyFeedbackText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale).combined(with: .move(edge: .bottom)),
                            removal: .opacity.combined(with: .scale).combined(with: .move(edge: .top))
                        ))
                        .onAppear {
                            // Use a longer delay to prevent rapid-click issues
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                // Only hide if we're still showing feedback (prevents race conditions)
                                if showingCopyFeedback {
                                    withAnimation(.easeOut(duration: 0.2)) {
                                        showingCopyFeedback = false
                                    }
                                }
                            }
                        }
                }
            }
        )
    }
    
    private func showCopyFeedback(_ text: String, at position: CGPoint) {
        // Cancel any existing timer and reset state immediately
        showingCopyFeedback = false
        
        copyFeedbackText = text
        copyFeedbackPosition = position
        
        // Small delay to ensure the reset animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(.easeIn(duration: 0.15)) {
                showingCopyFeedback = true
            }
        }
    }
}
