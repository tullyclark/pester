import Foundation

struct TimeEntry: Identifiable, Codable {
    let id: UUID
    var description: String
    var startTime: Date
    var endTime: Date?
    var deductHours: Double
    
    init(description: String, startTime: Date) {
        self.id = UUID()
        self.description = description
        self.startTime = startTime
        self.endTime = nil
        self.deductHours = 0.0
    }
    
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    
    var netDuration: TimeInterval {
        return max(0, duration - (deductHours * 3600)) // Convert hours to seconds
    }
    
    var isActive: Bool {
        endTime == nil
    }
    
    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    var formattedNetDuration: String {
        let hours = Int(netDuration) / 3600
        let minutes = Int(netDuration) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    var formattedStartTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: startTime)
    }
    
    var formattedEndTime: String {
        if let endTime = endTime {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            formatter.dateStyle = .none
            return formatter.string(from: endTime)
        } else {
            return "Active"
        }
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: startTime)
    }
}
