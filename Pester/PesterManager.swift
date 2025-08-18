import Foundation
import Combine

class TimeTrackerManager: ObservableObject {
    @Published var currentEntry: TimeEntry?
    @Published var timeEntries: [TimeEntry] = []
    @Published var isTracking = false
    @Published var showingClearConfirmation = false
    @Published var shouldShowReminderPrompt = false
    @Published var showingDeleteEntryConfirmation = false
    @Published var entryToDelete: TimeEntry?
    @Published var isSettingsOpen = false
    @Published var isConfirmationOpen = false
    
    // Reminder settings
    @Published var reminderInterval: Double = 5.0
    @Published var remindersEnabled: Bool = true
    @Published var reminderIntervalText: String = "5.0"
    @Published var stopForDayClicked: Bool = false
    
    // Timer settings
    @Published var timerRoundingMinutes: Int = 1
    @Published var progressiveSaveInterval: TimeInterval = 30.0 // Save every 30 seconds
    @Published var progressiveSaveIntervalText: String = "30"
    @Published var reminderAutoCloseSeconds: Double = 15.0 // Auto-close reminder after X seconds
    @Published var reminderAutoCloseSecondsText: String = "15"
    
    // Last task tracking
    private var lastTaskDescription: String = ""
    
    // Day navigation - using logical days instead of sessions
    @Published var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @Published var availableDates: [Date] = []
    
    // Simple blocked date system for reminders
    private let blockedDateKey = "BlockedDate"
    
    // Check if reminders are blocked for today
    private var isRemindersBlocked: Bool {
        if let blockedDate = userDefaults.object(forKey: blockedDateKey) as? Date {
            let today = Calendar.current.startOfDay(for: Date())
            let blockedDay = Calendar.current.startOfDay(for: blockedDate)
            return Calendar.current.isDate(blockedDay, inSameDayAs: today)
        }
        return false // No blocked date means reminders are allowed
    }
    
    // Public method to check if reminders are blocked
    func areRemindersBlocked() -> Bool {
        return isRemindersBlocked
    }
    
    private var timer: Timer?
    private var reminderTimer: Timer?
    private var progressiveSaveTimer: Timer?
    private let userDefaults = UserDefaults.standard
    private let timeEntriesKey = "TimeEntries"
    private let lastStartDateKey = "LastStartDate"
    // Keys for UserDefaults
    private let reminderIntervalKey = "reminderInterval"
    private let remindersEnabledKey = "remindersEnabled"
    private let timerRoundingMinutesKey = "TimerRoundingMinutes"
    private let progressiveSaveIntervalKey = "ProgressiveSaveInterval"
    private let reminderAutoCloseSecondsKey = "ReminderAutoCloseSeconds"
    private let lastTaskDescriptionKey = "LastTaskDescription"
    private let currentTimerKey = "CurrentTimer"
    
    init() {
        loadSettings()
        loadTimeEntries()
        loadCurrentTimer() // Load the current timer state on app launch
        checkAndAutoStart()
        startReminderTimer()
        
        // Ensure selected date is normalized to start of day
        selectedDate = Calendar.current.startOfDay(for: selectedDate)
        
        // Force update available dates
        updateAvailableDates()
        
        // On app start, clear any blocked date (allow reminders)
        userDefaults.removeObject(forKey: blockedDateKey)
        
        // Show reminder popup on app start
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if !self.isRemindersBlocked {
                self.shouldShowReminderPrompt = true
            }
        }
    }
    
    private func loadSettings() {
        reminderInterval = userDefaults.double(forKey: reminderIntervalKey)
        if reminderInterval == 0 {
            reminderInterval = 5.0
        }
        reminderIntervalText = String(format: "%.1f", reminderInterval)
        
        remindersEnabled = userDefaults.bool(forKey: remindersEnabledKey)
        
        timerRoundingMinutes = userDefaults.integer(forKey: timerRoundingMinutesKey)
        if timerRoundingMinutes == 0 {
            timerRoundingMinutes = 1
        }
        
        progressiveSaveInterval = userDefaults.double(forKey: progressiveSaveIntervalKey)
        if progressiveSaveInterval == 0 {
            progressiveSaveInterval = 30.0
        }
        progressiveSaveIntervalText = String(format: "%.0f", progressiveSaveInterval)
        
        reminderAutoCloseSeconds = userDefaults.double(forKey: reminderAutoCloseSecondsKey)
        if reminderAutoCloseSeconds == 0 {
            reminderAutoCloseSeconds = 15
        }
        reminderAutoCloseSecondsText = String(format: "%.0f", Double(reminderAutoCloseSeconds))
        
        // Debug: Print loaded settings
        print("🔍 Debug: loadSettings")
        print("  - reminderInterval: \(reminderInterval)")
        print("  - remindersEnabled: \(remindersEnabled)")
        print("  - timerRoundingMinutes: \(timerRoundingMinutes)")
        print("  - progressiveSaveInterval: \(progressiveSaveInterval)")
        print("  - reminderAutoCloseSeconds: \(reminderAutoCloseSeconds)")
    }
    
    private func saveSettings() {
        userDefaults.set(reminderInterval, forKey: reminderIntervalKey)
        userDefaults.set(remindersEnabled, forKey: remindersEnabledKey)
        userDefaults.set(timerRoundingMinutes, forKey: timerRoundingMinutesKey)
        userDefaults.set(progressiveSaveInterval, forKey: progressiveSaveIntervalKey)
        userDefaults.set(reminderAutoCloseSeconds, forKey: reminderAutoCloseSecondsKey)
    }
    
    func updateSettings() {
        saveSettings()
        startReminderTimer()
    }
    
    // MARK: - Day Navigation
    
    func selectDate(_ date: Date) {
        selectedDate = date
        // Don't call updateAvailableDates here as it can interfere with the selection
        // The available dates should be updated when entries change, not when selecting
    }
    
    func goToPreviousDay() {
        if let currentIndex = availableDates.firstIndex(of: selectedDate), currentIndex > 0 {
            selectedDate = availableDates[currentIndex - 1]
        }
    }
    
    func goToNextDay() {
        if let currentIndex = availableDates.firstIndex(of: selectedDate), currentIndex < availableDates.count - 1 {
            selectedDate = availableDates[currentIndex + 1]
        }
    }
    
    func goToToday() {
        // Go to the start of today, not the current time
        selectedDate = Calendar.current.startOfDay(for: Date())
        // Update available dates to ensure consistency
        updateAvailableDates()
    }
    
    private func updateAvailableDates() {
        var logicalDayDates: [Date] = []
        
        if timeEntries.isEmpty {
            // No entries, just add today
            let today = Calendar.current.startOfDay(for: Date())
            logicalDayDates.append(today)
        } else {
            // Group entries by calendar day (simpler approach)
            let calendar = Calendar.current
            var uniqueDays: Set<Date> = []
            
            for entry in timeEntries {
                let dayStart = calendar.startOfDay(for: entry.startTime)
                uniqueDays.insert(dayStart)
            }
            
            logicalDayDates = Array(uniqueDays).sorted(by: <)
        }
        
        // Set available dates
        availableDates = logicalDayDates
        
        // Ensure selected date is in the list
        if !availableDates.contains(selectedDate) {
            if let firstDate = availableDates.first {
                selectedDate = firstDate
            }
        }
    }
    
    func getEntriesForSelectedDate() -> [TimeEntry] {
        print("🔍 Debug: getEntriesForSelectedDate START")
        print("  - selectedDate: \(selectedDate)")
        print("  - timeEntries count: \(timeEntries.count)")
        
        // Simple approach: filter entries by calendar day
        let calendar = Calendar.current
        let selectedDayStart = calendar.startOfDay(for: selectedDate)
        let selectedDayEnd = calendar.date(byAdding: .day, value: 1, to: selectedDayStart) ?? selectedDayStart
        
        print("  - Filtering entries for day: \(selectedDayStart) to \(selectedDayEnd)")
        
        let filteredEntries = timeEntries.filter { entry in
            let inRange = entry.startTime >= selectedDayStart && entry.startTime < selectedDayEnd
            print("    - Entry '\(entry.description)': \(entry.startTime) in range: \(inRange)")
            return inRange
        }
        
        // Sort entries within the day: latest entries first (most recent at top)
        let sortedEntries = filteredEntries.sorted { entry1, entry2 in
            entry1.startTime > entry2.startTime
        }
        
        print("🔍 Debug: getEntriesForSelectedDate END")
        print("  - filtered entries count: \(filteredEntries.count)")
        print("  - sorted entries count: \(sortedEntries.count)")
        
        return sortedEntries
    }
    
    func getTotalTimeForSelectedDate() -> TimeInterval {
        let entries = getEntriesForSelectedDate()
        return entries.reduce(0) { total, entry in
            total + entry.netDuration
        }
    }
    
    private func startReminderTimer() {
        // Stop existing reminder timer
        reminderTimer?.invalidate()
        
        guard remindersEnabled && reminderInterval > 0 else { return }
        
        // Start new reminder timer with decimal support
        reminderTimer = Timer.scheduledTimer(withTimeInterval: reminderInterval * 60.0, repeats: true) { _ in
            DispatchQueue.main.async {
                // Only show reminder if reminders aren't blocked
                if !self.isRemindersBlocked {
                    self.shouldShowReminderPrompt = true
                }
            }
        }
    }
    
    private func checkAndAutoStart() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastStartDate = userDefaults.object(forKey: lastStartDateKey) as? Date ?? Date.distantPast
        
        // If it's a new day or first time running, auto-start
        if !Calendar.current.isDate(lastStartDate, inSameDayAs: today) {
            // Clear the blocked date for the new calendar day
            userDefaults.removeObject(forKey: blockedDateKey)
            
            // Clear old entries from previous days if they exist
            if !timeEntries.isEmpty {
                timeEntries.removeAll()
                saveTimeEntries()
            }
            
            // Auto-start tracking for the new day
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.startNewDay()
            }
        }
    }
    

    
    func startTracking(description: String) {
        // Check if we need to start a new day
        let today = Calendar.current.startOfDay(for: Date())
        if let lastStartDate = userDefaults.object(forKey: lastStartDateKey) as? Date {
            let lastStartDay = Calendar.current.startOfDay(for: lastStartDate)
            if !Calendar.current.isDate(lastStartDay, inSameDayAs: today) {
                // It's a new day, automatically start fresh
                startNewDay()
            }
        }
        
        // Reset the stop for day flag when starting a new task
        stopForDayClicked = false
        
        // Clear blocked date when starting a new timer (allow reminders again)
        userDefaults.removeObject(forKey: blockedDateKey)
        
        // Clean up any existing active entries before starting a new one
        cleanupExistingActiveEntries()
        
        // Create a new entry with no end time (active entry)
        let entry = TimeEntry(description: description, startTime: roundStartTimeDown(Date()))
        
        // Add the active entry to timeEntries immediately
        timeEntries.append(entry)
        
        // Set as current entry for tracking
        currentEntry = entry
        isTracking = true
        startTimer()
        startProgressiveSaveTimer()
        
        // Save the last task description for reminders
        lastTaskDescription = description
        userDefaults.set(description, forKey: lastTaskDescriptionKey)
        
        // Update last start date
        userDefaults.set(today, forKey: lastStartDateKey)
        
        // Save the new entry immediately
        saveTimeEntries()
    }
    
    func continueLastTask() {
        // Prefer continuing the most recent entry to avoid duplicating rows
        if let recent = timeEntries.sorted(by: { $0.startTime > $1.startTime }).first {
            continueFromEntry(recent)
            return
        }
        // Fallback: if no entries exist yet, start a new one using lastTaskDescription
        guard !lastTaskDescription.isEmpty else { return }
        startTracking(description: lastTaskDescription)
    }

    func continueFromEntry(_ entry: TimeEntry) {
        // Avoid duplicating: resume the same entry by clearing end time
        guard !isTracking else { return }
        guard let index = timeEntries.firstIndex(where: { $0.id == entry.id }) else { return }

        var updated = timeEntries[index]

        // Calculate break duration if the entry was previously ended
        if let previousEnd = updated.endTime {
            let gapSeconds = max(0, Date().timeIntervalSince(previousEnd))
            updated.deductHours += gapSeconds / 3600.0
        }

        updated.endTime = nil
        timeEntries[index] = updated

        currentEntry = updated
        isTracking = true
        lastTaskDescription = updated.description
        userDefaults.set(updated.description, forKey: lastTaskDescriptionKey)

        startTimer()
        startProgressiveSaveTimer()
        saveTimeEntries()
    }
    
    func stopTracking() {
        guard let entry = currentEntry else { return }
        
        // Round the end time up to nearest minute, then up to nearest increment
        let now = Date()
        let roundedEndTime = roundEndTimeUp(now)
        
        // Find and update the existing active entry in timeEntries
        if let index = timeEntries.firstIndex(where: { $0.id == entry.id }) {
            timeEntries[index].endTime = roundedEndTime
        }
        
        currentEntry = nil
        isTracking = false
        stopTimer()
        
        // Save immediately when stopping
        saveTimeEntries()
    }
    
    func pauseTracking() {
        guard let entry = currentEntry else { return }
        
        // Round the end time up to nearest minute, then up to nearest increment
        let now = Date()
        let roundedEndTime = roundEndTimeUp(now)
        
        // Find and update the existing active entry in timeEntries
        if let index = timeEntries.firstIndex(where: { $0.id == entry.id }) {
            timeEntries[index].endTime = roundedEndTime
        }
        
        currentEntry = nil
        isTracking = false
        
        stopTimer()
        saveTimeEntries()
    }
    
    func stopForTheDay() {
        // End the current day
        let today = Calendar.current.startOfDay(for: Date())
        
        // Set the stop for day flag
        stopForDayClicked = true
        
        // Set blocked date to today (block reminders for today)
        userDefaults.set(today, forKey: blockedDateKey)
        
        // If there's an active timer, stop and submit it first
        if isTracking, let entry = currentEntry {
            // Round the end time up to nearest minute, then up to nearest increment
            let roundedEndTime = roundEndTimeUp(Date())
            
            // Find and update the existing active entry in timeEntries
            if let index = timeEntries.firstIndex(where: { $0.id == entry.id }) {
                timeEntries[index].endTime = roundedEndTime
            }
            
            // Save the entry
            saveTimeEntries()
        }
        
        // Clear current entry and stop tracking
        currentEntry = nil
        isTracking = false
        stopTimer()
        
        // Save the last start date
        userDefaults.set(today, forKey: lastStartDateKey)
        
        // Update available dates after stopping
        updateAvailableDates()
    }
    
    func startNewDay() {
        // Reset the stop for day flag
        stopForDayClicked = false
        
        // Clear the blocked date (allow reminders again)
        userDefaults.removeObject(forKey: blockedDateKey)
        
        // Start a new day
        let today = Calendar.current.startOfDay(for: Date())
        
        // If there's an active entry from the previous day, complete it
        if let activeEntry = currentEntry, activeEntry.endTime == nil {
            // Round the end time to the end of the previous day
            let endOfPreviousDay = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
            let endOfDay = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: endOfPreviousDay) ?? endOfPreviousDay
            
            // Find and update the existing active entry in timeEntries
            if let index = timeEntries.firstIndex(where: { $0.id == activeEntry.id }) {
                timeEntries[index].endTime = endOfDay
            }
        }
        
        // Clear all time entries
        timeEntries.removeAll()
        saveTimeEntries()
        
        // Reset current entry
        currentEntry = nil
        isTracking = false
        stopTimer()
        
        // Set last start date to today
        userDefaults.set(today, forKey: lastStartDateKey)
        
        // Update available dates after starting new day
        updateAvailableDates()
    }
    

    
    func dismissReminderPrompt() {
        shouldShowReminderPrompt = false
    }
    

    
    func promptForReminder() {
        // Only show reminder if reminders aren't blocked
        if !isRemindersBlocked {
            shouldShowReminderPrompt = true
        }
    }
    
    func getLastTaskDescription() -> String {
        return lastTaskDescription
    }
    
    // MARK: - Time Entry Editing
    
    func editEntryTime(entryId: UUID, newStartTime: Date? = nil, newEndTime: Date? = nil) {
        guard let index = timeEntries.firstIndex(where: { $0.id == entryId }) else { return }
        
        var updatedEntry = timeEntries[index]
        
        if let newStartTime = newStartTime {
            updatedEntry.startTime = newStartTime
        }
        
        if let newEndTime = newEndTime {
            updatedEntry.endTime = newEndTime
        }
        
        timeEntries[index] = updatedEntry

        // If we're editing the active entry, keep currentEntry in sync so UI updates immediately
        if let current = currentEntry, current.id == entryId {
            var newCurrent = current
            if let newStartTime = newStartTime {
                newCurrent.startTime = newStartTime
            }
            if let newEndTime = newEndTime {
                newCurrent.endTime = newEndTime
            }
            currentEntry = newCurrent
        }
        saveTimeEntries()
        updateAvailableDates()
    }
    
    func editEntryDescription(entryId: UUID, newDescription: String) {
        guard let index = timeEntries.firstIndex(where: { $0.id == entryId }) else { return }
        
        var updatedEntry = timeEntries[index]
        updatedEntry.description = newDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        
        timeEntries[index] = updatedEntry
        
        // If we're editing the active entry, keep currentEntry and lastTaskDescription in sync
        if let current = currentEntry, current.id == entryId {
            var newCurrent = current
            newCurrent.description = updatedEntry.description
            currentEntry = newCurrent
            lastTaskDescription = updatedEntry.description
            userDefaults.set(updatedEntry.description, forKey: lastTaskDescriptionKey)
        }
        saveTimeEntries()
    }
    
    func updateEntryDeductHours(entryId: UUID, deductHours: Double) {
        guard let index = timeEntries.firstIndex(where: { $0.id == entryId }) else { return }
        
        var updatedEntry = timeEntries[index]
        updatedEntry.deductHours = deductHours
        
        timeEntries[index] = updatedEntry
        saveTimeEntries()
    }
    
    func handleReminderResponse(newDescription: String) {
        let trimmedDescription = newDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // If description is empty, keep current task
        guard !trimmedDescription.isEmpty else {
            dismissReminderPrompt()
            return
        }
        
        // If description is the same as current task, continue it
        if let currentEntry = currentEntry, currentEntry.description == trimmedDescription {
            // Same task, just continue (do nothing)
            dismissReminderPrompt()
            return
        }
        
        // Different task, stop current and start new one
        if isTracking {
            stopTracking()
        }
        
        // Start new task
        startTracking(description: trimmedDescription)
        dismissReminderPrompt()
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.objectWillChange.send()
        }
        
        // Start progressive saving timer
        startProgressiveSaveTimer()
    }
    
    private func startProgressiveSaveTimer() {
        progressiveSaveTimer?.invalidate()
        progressiveSaveTimer = Timer.scheduledTimer(withTimeInterval: progressiveSaveInterval, repeats: true) { _ in
            self.saveTimeEntries()
            self.saveCurrentTimer()
        }
    }
    
    private func saveCurrentTimer() {
        // Save current timer state to UserDefaults
        if let currentEntry = currentEntry {
            let currentTimerData = CurrentTimerData(
                id: currentEntry.id,
                description: currentEntry.description,
                startTime: currentEntry.startTime,
                isTracking: isTracking
            )
            
            if let encoded = try? JSONEncoder().encode(currentTimerData) {
                userDefaults.set(encoded, forKey: currentTimerKey)
            }
        } else {
            // Clear current timer data if not tracking
            userDefaults.removeObject(forKey: currentTimerKey)
        }
    }
    
    private func loadCurrentTimer() {
        // Load current timer state from UserDefaults
        if let data = userDefaults.data(forKey: currentTimerKey),
           let currentTimerData = try? JSONDecoder().decode(CurrentTimerData.self, from: data) {
            
            // Restore current timer if it was tracking
            if currentTimerData.isTracking {
                // Try to find the existing entry by ID first
                if let existingEntry = timeEntries.first(where: { $0.id == currentTimerData.id }) {
                    // Found existing entry, use it
                    currentEntry = existingEntry
                    isTracking = true
                    startTimer()
                } else {
                    // Entry not found (maybe it was deleted), create a new one
                    let activeEntry = TimeEntry(description: currentTimerData.description, startTime: currentTimerData.startTime)
                    timeEntries.append(activeEntry)
                    currentEntry = activeEntry
                    isTracking = true
                    startTimer()
                }
            }
        }
        
        // Clean up any duplicate active entries (safety measure)
        cleanupDuplicateActiveEntries()
    }
    
    private func cleanupDuplicateActiveEntries() {
        // Find all active entries
        let activeEntries = timeEntries.filter { $0.endTime == nil }
        
        // If we have more than one active entry, keep only the most recent one
        if activeEntries.count > 1 {
            // Sort by start time (most recent first)
            let sortedActiveEntries = activeEntries.sorted { $0.startTime > $1.startTime }
            
            // Keep only the most recent active entry
            let entryToKeep = sortedActiveEntries.first!
            
            // Remove all other active entries
            timeEntries.removeAll { entry in
                entry.endTime == nil && entry.id != entryToKeep.id
            }
            
            // Update currentEntry if it was one of the removed ones
            if let current = currentEntry, current.endTime == nil {
                if !timeEntries.contains(where: { $0.id == current.id }) {
                    currentEntry = entryToKeep
                }
            }
            
            // Save the cleaned up entries
            saveTimeEntries()
        }
    }
    
    private func cleanupExistingActiveEntries() {
        // Complete any existing active entries with the current time
        let now = Date()
        let roundedEndTime = roundEndTimeUp(now)
        
        for (index, entry) in timeEntries.enumerated() {
            if entry.endTime == nil {
                timeEntries[index].endTime = roundedEndTime
            }
        }
        
        // Clear any current entry that might be active
        if let current = currentEntry, current.endTime == nil {
            currentEntry = nil
            isTracking = false
            stopTimer()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        
        progressiveSaveTimer?.invalidate()
        progressiveSaveTimer = nil
    }
    
    private func roundTime(_ timeInterval: TimeInterval) -> TimeInterval {
        let minutes = timeInterval / 60.0
        let roundedMinutes = ceil(minutes / Double(timerRoundingMinutes)) * Double(timerRoundingMinutes)
        return roundedMinutes * 60.0
    }
    
    // Round start time down using Unix timestamps
    private func roundStartTimeDown(_ date: Date) -> Date {
        let timestamp = date.timeIntervalSince1970
        
        // Round down to nearest minute (remove seconds)
        let minuteTimestamp = floor(timestamp / 60.0) * 60.0
        
        // Round down to nearest increment
        let incrementSeconds = Double(timerRoundingMinutes * 60)
        let roundedTimestamp = floor(minuteTimestamp / incrementSeconds) * incrementSeconds
        
        let result = Date(timeIntervalSince1970: roundedTimestamp)
        
        print("🔍 Debug: roundStartTimeDown")
        print("  - Original: \(date)")
        print("  - Unix timestamp: \(timestamp)")
        print("  - Minute rounded: \(minuteTimestamp)")
        print("  - Final rounded: \(roundedTimestamp)")
        print("  - Result: \(result)")
        
        return result
    }
    
    // Round end time up using Unix timestamps
    private func roundEndTimeUp(_ date: Date) -> Date {
        let timestamp = date.timeIntervalSince1970
        
        // Round up to nearest minute (next minute start)
        let minuteTimestamp = ceil(timestamp / 60.0) * 60.0
        
        // Round up to nearest increment
        let incrementSeconds = Double(timerRoundingMinutes * 60)
        let roundedTimestamp = ceil(minuteTimestamp / incrementSeconds) * incrementSeconds
        
        let result = Date(timeIntervalSince1970: roundedTimestamp)
        
        print("🔍 Debug: roundEndTimeUp")
        print("  - Original: \(date)")
        print("  - Unix timestamp: \(timestamp)")
        print("  - Minute rounded: \(minuteTimestamp)")
        print("  - Final rounded: \(roundedTimestamp)")
        print("  - Result: \(result)")
        
        return result
    }
    
    func deleteEntry(_ entry: TimeEntry) {
        timeEntries.removeAll { $0.id == entry.id }
        saveTimeEntries()
    }
    
    func requestDeleteEntry(_ entry: TimeEntry) {
        entryToDelete = entry
        showingDeleteEntryConfirmation = true
    }
    
    func confirmDeleteEntry() {
        if let entry = entryToDelete {
            deleteEntry(entry)
            entryToDelete = nil
        }
        showingDeleteEntryConfirmation = false
    }
    
    func requestClearAllData() {
        showingClearConfirmation = true
    }
    
    func clearAllData() {
        timeEntries.removeAll()
        currentEntry = nil
        isTracking = false
        stopTimer()
        saveTimeEntries()
        
        // Reset the last start date
        userDefaults.removeObject(forKey: lastStartDateKey)
        
        // Auto-start for the new day
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.startNewDay()
        }
    }
    
    func getTotalTimeForToday() -> TimeInterval {
        let today = Calendar.current.startOfDay(for: Date())
        let todayEntries = timeEntries.filter { entry in
            Calendar.current.isDate(entry.startTime, inSameDayAs: today)
        }
        
        return todayEntries.reduce(0) { total, entry in
            total + entry.netDuration
        }
    }
    
    func getTotalTimeForWeek() -> TimeInterval {
        let calendar = Calendar.current
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        
        let weekEntries = timeEntries.filter { entry in
            entry.startTime >= weekStart
        }
        
        return weekEntries.reduce(0) { total, entry in
            total + entry.netDuration
        }
    }
    
    private func saveTimeEntries() {
        if let encoded = try? JSONEncoder().encode(timeEntries) {
            userDefaults.set(encoded, forKey: timeEntriesKey)
        }
        // Also save current timer state
        saveCurrentTimer()
    }
    
    private func loadTimeEntries() {
        print("🔍 Debug: loadTimeEntries START")
        print("  - timeEntriesKey: \(timeEntriesKey)")
        
        if let data = userDefaults.data(forKey: timeEntriesKey) {
            print("  - Found data in UserDefaults, size: \(data.count) bytes")
            
            if let entries = try? JSONDecoder().decode([TimeEntry].self, from: data) {
                print("  - Successfully decoded \(entries.count) entries")
                timeEntries = entries
                
                // Debug each entry
                for (index, entry) in entries.enumerated() {
                    print("    - Entry \(index): '\(entry.description)' - start: \(entry.startTime) - end: \(entry.endTime?.description ?? "nil")")
                }
                
                updateAvailableDates()
                
                print("  - After updateAvailableDates:")
                print("    - availableDates count: \(availableDates.count)")
                print("    - selectedDate: \(selectedDate)")
            } else {
                print("  - Failed to decode entries from data")
            }
        } else {
            print("  - No data found in UserDefaults for key: \(timeEntriesKey)")
            timeEntries = []
        }
        
        print("🔍 Debug: loadTimeEntries END - timeEntries count: \(timeEntries.count)")
    }
    
    // MARK: - Debug Methods
    
    func debugUserDefaults() {
        print("🔍 Debug: UserDefaults Contents")
        print("  - timeEntriesKey (\(timeEntriesKey)): \(userDefaults.object(forKey: timeEntriesKey) != nil ? "Has data" : "No data")")
        print("  - lastStartDateKey (\(lastStartDateKey)): \(userDefaults.object(forKey: lastStartDateKey) ?? "No data")")
        print("  - reminderIntervalKey (\(reminderIntervalKey)): \(userDefaults.double(forKey: reminderIntervalKey))")
        print("  - remindersEnabledKey (\(remindersEnabledKey)): \(userDefaults.bool(forKey: remindersEnabledKey))")
        print("  - timerRoundingMinutesKey (\(timerRoundingMinutesKey)): \(userDefaults.integer(forKey: timerRoundingMinutesKey))")
        print("  - progressiveSaveIntervalKey (\(progressiveSaveIntervalKey)): \(userDefaults.double(forKey: progressiveSaveIntervalKey))")
        print("  - reminderAutoCloseSecondsKey (\(reminderAutoCloseSecondsKey)): \(userDefaults.double(forKey: reminderAutoCloseSecondsKey))")
        print("  - lastTaskDescriptionKey (\(lastTaskDescriptionKey)): \(userDefaults.string(forKey: lastTaskDescriptionKey) ?? "No data")")
        print("  - currentTimerKey (\(currentTimerKey)): \(userDefaults.object(forKey: currentTimerKey) != nil ? "Has data" : "No data")")
        
        print("  - Current instance variables:")
        print("    - selectedDate: \(selectedDate)")
        print("    - availableDates count: \(availableDates.count)")
        print("    - timeEntries count: \(timeEntries.count)")
        print("    - isTracking: \(isTracking)")
        print("    - stopForDayClicked: \(stopForDayClicked)")
        print("    - isRemindersBlocked: \(isRemindersBlocked)")
    }

    // MARK: - Debug/demo data
    #if DEBUG
    func fillTomorrowWithExampleEntries() {
        let calendar = Calendar.current
        let today = Date()
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today)) else { return }

        func makeDate(hour: Int, minute: Int) -> Date {
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: tomorrow) ?? tomorrow
        }

        var demoEntries: [TimeEntry] = []

        // Example blocks
        var e1 = TimeEntry(description: "Design review", startTime: makeDate(hour: 9, minute: 0))
        e1.endTime = makeDate(hour: 10, minute: 30)
        demoEntries.append(e1)

        var e2 = TimeEntry(description: "Implement Feature X", startTime: makeDate(hour: 10, minute: 45))
        e2.endTime = makeDate(hour: 12, minute: 0)
        demoEntries.append(e2)

        var e3 = TimeEntry(description: "Bug fixes and code cleanup", startTime: makeDate(hour: 13, minute: 0))
        e3.endTime = makeDate(hour: 15, minute: 15)
        e3.deductHours = 0.25
        demoEntries.append(e3)

        var e4 = TimeEntry(description: "Documentation and planning", startTime: makeDate(hour: 15, minute: 30))
        e4.endTime = makeDate(hour: 17, minute: 0)
        demoEntries.append(e4)

        // Remove any existing tomorrow entries to avoid duplicates between runs
        let startOfTomorrow = calendar.startOfDay(for: tomorrow)
        let startOfDayAfterTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfTomorrow) ?? startOfTomorrow
        timeEntries.removeAll { entry in
            entry.startTime >= startOfTomorrow && entry.startTime < startOfDayAfterTomorrow
        }

        // Append and persist
        timeEntries.append(contentsOf: demoEntries)
        timeEntries.sort { $0.startTime > $1.startTime }
        saveTimeEntries()
        updateAvailableDates()
    }
    #endif

    func fillTodayWithExampleEntries() {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        guard let todayEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) else { return }

        // Stop active tracking for a clean demo state
        if isTracking {
            stopTracking()
        }

        func makeDate(_ hour: Int, _ minute: Int) -> Date {
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: todayStart) ?? todayStart
        }

        // Remove existing today's entries
        timeEntries.removeAll { entry in
            entry.startTime >= todayStart && entry.startTime < todayEnd
        }

        var demo: [TimeEntry] = []
        var e1 = TimeEntry(description: "Standup + plan", startTime: makeDate(9, 0))
        e1.endTime = makeDate(9, 30)
        demo.append(e1)

        var e2 = TimeEntry(description: "Feature work", startTime: makeDate(9, 45))
        e2.endTime = makeDate(12, 0)
        demo.append(e2)

        var e3 = TimeEntry(description: "Lunch / emails", startTime: makeDate(12, 30))
        e3.endTime = makeDate(13, 15)
        e3.deductHours = 0.50
        demo.append(e3)

        var e4 = TimeEntry(description: "Reviews + fixes", startTime: makeDate(13, 30))
        e4.endTime = makeDate(15, 0)
        demo.append(e4)

        var e5 = TimeEntry(description: "Docs + wrap up", startTime: makeDate(15, 15))
        e5.endTime = makeDate(17, 0)
        demo.append(e5)

        timeEntries.append(contentsOf: demo)
        timeEntries.sort { $0.startTime > $1.startTime }
        saveTimeEntries()
        updateAvailableDates()
        selectDate(todayStart)
    }
}

// MARK: - Current Timer Data Structure
struct CurrentTimerData: Codable {
    let id: UUID
    let description: String
    let startTime: Date
    let isTracking: Bool
}
