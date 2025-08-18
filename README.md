## Pester – macOS Menu Bar Time Tracker

Pester is a lightweight, persistent time tracker that lives in your macOS menu bar. It keeps you focused with gentle check‑ins, fast controls, and clean CSV exports you can drop into invoices or reports.

### Highlights
- **Menu bar first**: Start/stop/continue from the menu bar. Context menu for quick actions.
- **Gentle reminders**: Configurable check‑ins with optional auto‑close so you stay on task.
- **Inline edits**: Click to edit description, start/end times, and deducted hours.
- **Smart rounding**: Round start/end to your preferred minute increment.
- **Accurate net time**: Live timer reflects deductions automatically.
- **Scoped export/copy**: Day, Week, Month, or All Entries as CSV.
- **No accounts. No cloud.** Data stays on your Mac. See Privacy below.

### CSV Format
When you copy or export, CSV rows include per‑entry start and end:

Header columns:
```
Start Date,Start Time,End Date,End Time,Duration,Net Duration,Deducted (h),Description
```

- Dates: `yyyy-MM-dd`
- File name on export: `Pester_YYYY_MM_DD_HHMMSS.csv`

### Installing (from source)
Requirements:
- macOS 13+
- Xcode 15+

Steps:
1. Open `Pester.xcodeproj` in Xcode.
2. Select the `TimeTrackerApp` scheme (or the app scheme shown).
3. Set a signing team if prompted (Targets → Signing & Capabilities).
4. Build & Run.

### Using Pester
- **Start a task**: Type a description and click Play. The timer rounds and starts.
- **Continue**: If no timer is running, a Continue button appears on the most recent entry, resuming it and accounting for breaks via deducted hours.
- **Stop**: Stop the current task; rounding is applied.
- **Stop for the day**: Ends the day and pauses reminders.
- **Edit in place**: Click description, start/end times, or deducted hours to change them.
- **Copy/Export**: Click the copy or export icons; pick Day/Week/Month/All. Copy sends CSV to the clipboard; Export saves a CSV file.
- **Quick copy**: ⌘+Click on a field (description/time/deducted) to copy its value.

### Settings
- **Reminders**: Enable/disable, check‑in interval (minutes), auto‑close seconds.
- **Timer rounding**: Round to N minutes.
- **Auto‑save**: Interval for progressive saving.
- **Data management**: Clear All Time Entries, and Fill Today with Demo Entries (for screenshots/testing).

### Privacy
Pester does not collect or transmit personal data. All data is stored locally on your device. See [`PRIVACY.md`](PRIVACY.md).

### Support
Questions or feedback? Email `contact@tullyclark.com.au`.

### Roadmap / Ideas
- Optional categories/projects
- CSV customization
- Optional menubar text (current task / total time)

### Acknowledgments
Built with SwiftUI for macOS.


