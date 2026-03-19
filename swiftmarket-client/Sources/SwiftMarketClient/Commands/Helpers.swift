import Foundation

func printError(_ message: String) {
    let lines = message.split(separator: "\n", omittingEmptySubsequences: false)
    guard let first = lines.first else {
        fputs("Error:\n", stderr)
        return
    }
    fputs("Error: \(first)\n", stderr)
    for line in lines.dropFirst() {
        fputs("\(line)\n", stderr)
    }
}

func handleAPIError(_ error: Error) {
    if let apiErr = error as? APIError {
        printError(apiErr.message)
    } else {
        printError(error.localizedDescription)
    }
}

// MARK: - Formatting

private let dayFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd"
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone(secondsFromGMT: 0)
    return f
}()

func formatDate(_ date: Date?) -> String {
    guard let date else { return "—" }
    return dayFormatter.string(from: date)
}

func formatPriceEUR(_ price: Double) -> String {
    String(format: "%.2f€", price)
}

func shortUUID(_ id: UUID) -> String {
    let s = id.uuidString
    let prefix = String(s.prefix(8))
    return "\(prefix)-..."
}

func padField(_ text: String, width: Int, truncate: Bool = true) -> String {
    if truncate, text.count > width {
        if width <= 3 { return String(repeating: ".", count: width) }
        let end = text.index(text.startIndex, offsetBy: width - 3)
        return String(text[..<end]) + "..."
    }
    if text.count < width {
        return text + String(repeating: " ", count: width - text.count)
    }
    return text
}

let tableDivider = String(repeating: "─", count: 65)
