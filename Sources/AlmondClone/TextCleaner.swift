import Foundation

enum TextCleaner {
    private static let fillerPatterns = [
        "\\buh\\b",
        "\\bum\\b",
        "\\berm\\b",
        "\\blike\\b(?=,?\\s)",
        "\\byou know\\b"
    ]

    static func clean(_ input: String) -> String {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)

        for pattern in fillerPatterns {
            text = text.replacingOccurrences(
                of: pattern,
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
        }

        text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: "\\s+([,.!?;:])", with: "$1", options: .regularExpression)

        if let first = text.first {
            text.replaceSubrange(text.startIndex...text.startIndex, with: String(first).uppercased())
        }

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
