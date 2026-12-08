import Foundation

/// Formats the remaining time of an awake session for the menu bar.
enum CountdownFormatter {
    /// Returns `m:ss` or `h:mm:ss`, rounding partial seconds up so a timer
    /// never appears to finish early.
    static func string(from interval: TimeInterval) -> String {
        let totalSeconds = max(0, Int(interval.rounded(.up)))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }
}
