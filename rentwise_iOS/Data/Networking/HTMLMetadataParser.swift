import Foundation

/// Pure HTML metadata parser used by `URLImportServiceImpl`.
/// Deliberately simple and dependency-free: extracts Open Graph tags,
/// JSON-LD offers and the `<title>` fallback. Best-effort by design —
/// it returns whatever it finds, never throws.
enum HTMLMetadataParser {
    /// Extracts listing metadata from an HTML document.
    static func parse(html: String, sourceURL: URL) -> PropertyDraft {
        PropertyDraft(
            title: extractMetaProperty(html, "og:title") ?? extractTitleTag(html),
            monthlyRent: extractPrice(html),
            imageURL: extractMetaProperty(html, "og:image").flatMap(URL.init(string:)),
            originalURL: sourceURL
        )
    }

    // MARK: - Private

    private static func extractMetaProperty(_ html: String, _ property: String) -> String? {
        // Matches <meta property="og:title" content="..."> in both attribute
        // orders, and name= variants (some portals use name instead).
        let patterns = [
            "<meta[^>]+(?:property|name)=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"'][^>]+content=[\"']([^\"']*)[\"']",
            "<meta[^>]+content=[\"']([^\"']*)[\"'][^>]+(?:property|name)=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"']"
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: html) {
                let decoded = match
                    .replacing("&amp;", with: "&")
                    .replacing("&quot;", with: "\"")
                    .replacing("&#39;", with: "'")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !decoded.isEmpty { return decoded }
            }
        }
        return nil
    }

    private static func extractTitleTag(_ html: String) -> String? {
        guard let match = firstMatch(pattern: "<title[^>]*>([^<]*)</title>", in: html) else {
            return nil
        }
        let decoded = match
            .replacing("&amp;", with: "&")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return decoded.isEmpty ? nil : decoded
    }

    private static func extractPrice(_ html: String) -> Double? {
        // JSON-LD offers are the most structured source: "price": "1250".
        if let match = firstMatch(pattern: "\"price\"\\s*:\\s*\"?([0-9]+(?:[.,][0-9]{1,2})?)\"?", in: html),
           let price = Double(match.replacing(",", with: ".")) {
            return price
        }
        // Fallback: Open Graph product price.
        if let raw = extractMetaProperty(html, "product:price:amount"),
           let price = Double(raw.replacing(",", with: ".")) {
            return price
        }
        return nil
    }

    private static func firstMatch(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range),
              match.numberOfRanges > 1,
              let capture = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[capture])
    }
}
