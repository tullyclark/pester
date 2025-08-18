import SwiftUI

struct ContentView: View {
    @StateObject private var timeTrackerManager = TimeTrackerManager()
    @State private var newTaskDescription = ""
    @State private var showingInputAlert = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Current timer display
                VStack(spacing: 16) {
                    if let currentEntry = timeTrackerManager.currentEntry {
                        Text("Currently tracking:")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text(currentEntry.description)
                            .font(.title)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Text(formatElapsedTime(currentEntry.startTime))
                            .font(.system(size: 48, weight: .medium, design: .monospaced))
                            .foregroundColor(.blue)
                        
                        HStack(spacing: 20) {
                            Button("Stop") {
                                timeTrackerManager.stopTracking()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                            
                            Button("Pause") {
                                timeTrackerManager.pauseTracking()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                        }
                        
                        // Stop for the day button
                        Button("Stop for the Day") {
                            timeTrackerManager.stopForTheDay()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .foregroundColor(.orange)
                    } else {
                        Text("No active timer")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Button("Start New Task") {
                            showingInputAlert = true
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        
                        // Start new day button
                        if !timeTrackerManager.timeEntries.isEmpty {
                            Button("Start New Day") {
                                timeTrackerManager.startNewDay()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                            .foregroundColor(.green)
                        }
                    }
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(12)
                
                // Summary cards
                HStack(spacing: 20) {
                    SummaryCard(
                        title: "Today",
                        value: formatTimeInterval(timeTrackerManager.getTotalTimeForToday()),
                        color: .green
                    )
                    
                    SummaryCard(
                        title: "This Week",
                        value: formatTimeInterval(timeTrackerManager.getTotalTimeForWeek()),
                        color: .blue
                    )
                }
                
                // Time entries list
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Time Entries")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Spacer()
                        
                        Button("Clear All") {
                            timeTrackerManager.requestClearAllData()
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.red)
                    }
                    
                    if timeTrackerManager.timeEntries.isEmpty {
                        Text("No time entries yet. Start tracking to see your history!")
                            .foregroundColor(.secondary)
                            .padding()
                    } else {
                        List {
                            ForEach(timeTrackerManager.timeEntries) { entry in
                                TimeEntryRow(entry: entry, onDelete: {
                                    timeTrackerManager.deleteEntry(entry)
                                }, timeTrackerManager: timeTrackerManager)
                            }
                        }
                        .frame(maxHeight: 300)
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Pester")
            .alert("What are you working on?", isPresented: $showingInputAlert) {
                TextField("Task description", text: $newTaskDescription)
                Button("Start") {
                    if !newTaskDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        timeTrackerManager.startTracking(description: newTaskDescription.trimmingCharacters(in: .whitespacesAndNewlines))
                        newTaskDescription = ""
                    }
                }
                Button("Cancel", role: .cancel) {
                    newTaskDescription = ""
                }
            }
            .alert("Clear All Data?", isPresented: $timeTrackerManager.showingClearConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Clear All", role: .destructive) {
                    timeTrackerManager.clearAllData()
                }
            } message: {
                Text("This will permanently delete all your time entries and start a new day. This action cannot be undone.")
            }


        }
    }
    
    private func formatElapsedTime(_ startTime: Date) -> String {
        let elapsed = Date().timeIntervalSince(startTime)
        let hours = Int(elapsed) / 3600
        let minutes = Int(elapsed) % 3600 / 60
        let seconds = Int(elapsed) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    private func formatTimeInterval(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = Int(interval) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}
