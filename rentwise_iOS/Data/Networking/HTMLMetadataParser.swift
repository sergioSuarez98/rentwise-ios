import Foundation

/// Pure HTML metadata parser used by `URLImportServiceImpl`.
/// Deliberately simple and dependency-free: extracts Open Graph tags,
/// JSON-LD offers, `product:price:amount` meta and visible monthly-price
/// text. Best-effort by design — it returns whatever it finds, never throws.
enum HTMLMetadataParser {
    /// Extracts listing metadata from an HTML document.
    static func parse(html: String, sourceURL: URL) -> PropertyDraft {
        let title = cleanTitle(extractMetaProperty(html, "og:title") ?? extractTitleTag(html))
        return PropertyDraft(
            title: title,
            monthlyRent: extractPrice(html),
            city: extractCity(fromTitle: title),
            surfaceArea: extractSurfaceArea(html),
            bedrooms: extractBedrooms(html),
            imageURL: extractMetaProperty(html, "og:image").flatMap(URL.init(string:)),
            originalURL: sourceURL
        )
    }

    // MARK: - Title

    /// Decodes HTML entities and strips the trailing portal suffix
    /// (" — idealista", "| fotocasa", …) so the prefilled title is clean.
    private static func cleanTitle(_ raw: String?) -> String? {
        guard var title = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
            return nil
        }
        title = decodeEntities(title)
        if let range = title.range(
            of: "\\s*[—–|]\\s*(idealista|fotocasa|habitaclia|pisos\\.com|piso\\.com)\\s*$",
            options: [.regularExpression, .caseInsensitive]
        ) {
            title = String(title[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return title.isEmpty ? nil : title
    }

    /// Portal titles follow the pattern "Alquiler de piso en <street or
    /// district>, <City>" — the last comma-separated segment after "en"
    /// is the city. Best-effort: returns nil when the shape does not match.
    static func extractCity(fromTitle title: String?) -> String? {
        guard let title,
              let enRange = title.range(of: " en ") else {
            return nil
        }
        let remainder = String(title[enRange.upperBound...])
        guard let last = remainder.split(separator: ",").last else {
            return nil
        }
        let city = last.trimmingCharacters(in: .whitespacesAndNewlines)
        return city.isEmpty ? nil : city
    }

    /// Decodes decimal (`&#8212;`), hexadecimal (`&#x2014;`) and the common
    /// named HTML entities. Anything undecodable is left as-is.
    private static func decodeEntities(_ text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "&#(x?)([0-9a-fA-F]+);") else {
            return text
        }
        var result = ""
        var last = text.startIndex
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let full = Range(match.range, in: text),
                  let codeRange = Range(match.range(at: 2), in: text) else {
                continue
            }
            result += text[last..<full.lowerBound]
            let isHex = match.range(at: 1).length > 0
            let code = isHex ? UInt32(text[codeRange], radix: 16) : UInt32(text[codeRange])
            if let code, let scalar = Unicode.Scalar(code) {
                result += String(Character(scalar))
            }
            last = full.upperBound
        }
        result += text[last...]
        return result
            .replacing("&amp;", with: "&")
            .replacing("&quot;", with: "\"")
            .replacing("&#39;", with: "'")
            .replacing("&nbsp;", with: " ")
            .replacing("&lt;", with: "<")
            .replacing("&gt;", with: ">")
    }

    // MARK: - Price

    private static func extractPrice(_ html: String) -> Double? {
        // 1. JSON-LD quoted: "price": "1.600 €" / "price": "1250"
        if let match = firstMatch(pattern: "\"price\"\\s*:\\s*\"([^\"]+)\"", in: html),
           let price = parseSpanishNumber(match) {
            return price
        }
        // 2. JSON-LD unquoted: "price": 1250
        if let match = firstMatch(pattern: "\"price\"\\s*:\\s*([0-9]+(?:\\.[0-9]+)?)", in: html),
           let price = Double(match) {
            return price
        }
        // 3. Open Graph product price.
        if let raw = extractMetaProperty(html, "product:price:amount"),
           let price = parseSpanishNumber(raw) {
            return price
        }
        // 4. Visible monthly price: "1.600 €/mes". Requiring the "/mes"
        // suffix avoids picking surface prices ("21,33 €/m²") or deposits.
        if let match = firstMatch(
            pattern: "([0-9]{1,3}(?:\\.[0-9]{3})+|[0-9]{3,})(?:,[0-9]{2})?\\s*€\\s*/\\s*mes",
            in: html
        ), let price = parseSpanishNumber(match) {
            return price
        }
        return nil
    }

    /// Parses Spanish-formatted amounts: "1.600" (thousands dot),
    /// "1.234,56" (decimal comma) and plain "1250".
    private static func parseSpanishNumber(_ raw: String) -> Double? {
        var text = raw
            .replacing("€", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard text.contains(where: \.isNumber) else { return nil }
        if text.contains(",") {
            text = text.replacing(".", with: "").replacing(",", with: ".")
        } else if text.range(of: #"^\d{1,3}(\.\d{3})+$"#, options: .regularExpression) != nil {
            text = text.replacing(".", with: "")
        }
        return Double(text)
    }

    // MARK: - Surface & bedrooms

    /// Extracts the surface in m². Structured data first (JSON-LD), then
    /// visible text like "85 m²". Price-per-m² values ("21,33 €/m²") never
    /// match: the digits there are not adjacent to the m² token. The
    /// leading/trailing digit guards keep "2500 m²" from matching "500".
    static func extractSurfaceArea(_ html: String) -> Double? {
        // 1. JSON-LD floorSize block: "floorSize": {"@type": "FloorSize", "value": "85"}
        if let match = firstMatch(
            pattern: #"\"floorSize\"\s*:\s*\{[^}]*\"value\"\s*:\s*\"?([0-9]+(?:[.,][0-9]+)?)\"?"#,
            in: html
        ), let value = parseSpanishNumber(match), isValidSurface(value) {
            return value
        }
        // 2. JSON-LD surfaceArea: "surfaceArea": "85" / "surfaceArea": 85
        if let match = firstMatch(pattern: #"\"surfaceArea\"\s*:\s*\"?([0-9]+(?:[.,][0-9]+)?)\"?"#, in: html),
           let value = parseSpanishNumber(match), isValidSurface(value) {
            return value
        }
        // 3. Visible text: "85 m²" / "85 m2".
        guard let match = firstMatch(
            pattern: #"(?<![0-9])([0-9]{2,3}(?:[.,][0-9])?)(?![0-9])\s*m[²2]"#,
            in: html
        ), let value = parseSpanishNumber(match), isValidSurface(value) else {
            return nil
        }
        return value
    }

    /// Extracts the bedroom count. Structured data only: visible text is
    /// too ambiguous ("hab", "dormitorios", room counts of buildings…).
    static func extractBedrooms(_ html: String) -> Int? {
        let patterns = [
            #"\"numberOfRooms\"\s*:\s*\"?([0-9]+)"?"#,
            #"\"numberOfRooms\"\s*:\s*\{[^}]*\"value\"\s*:\s*\"?([0-9]+)"?"#,
            #"\"bedrooms\"\s*:\s*\"?([0-9]+)"?"#
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: html), let rooms = Int(match), rooms <= 20 {
                return rooms
            }
        }
        return nil
    }

    /// Sanity bounds for a surface value: filters stray matches like
    /// "0 m²" or thousand-scale numbers that are not surfaces.
    private static func isValidSurface(_ value: Double) -> Bool {
        value >= 10 && value <= 1000
    }

    // MARK: - Visible text (AI enrichment input)

    /// Strips scripts, styles, comments and tags, decodes entities and
    /// collapses whitespace, returning the visible text of the page capped
    /// to `limit` characters. This is the input the AI provider analyzes
    /// for enrichment — raw HTML would waste tokens on markup.
    static func visibleText(html: String, limit: Int = 8000) -> String {
        var text = html
        for pattern in [
            "<script\\b[^>]*>[\\s\\S]*?</script>",
            "<style\\b[^>]*>[\\s\\S]*?</style>",
            "<!--[\\s\\S]*?-->",
            "<(head|nav|footer)\\b[^>]*>[\\s\\S]*?</\\1>",
        ] {
            text = replacingMatches(of: pattern, in: text, with: " ")
        }
        text = replacingMatches(of: "<[^>]+>", in: text, with: " ")
        text = decodeEntities(text)
        let collapsed = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return String(collapsed.prefix(limit))
    }

    private static func replacingMatches(of pattern: String, in text: String, with replacement: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return text
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: replacement)
    }

    // MARK: - Generic extraction

    private static func extractMetaProperty(_ html: String, _ property: String) -> String? {
        // Matches <meta property="og:title" content="..."> in both attribute
        // orders, and name= variants (some portals use name instead).
        let patterns = [
            "<meta[^>]+(?:property|name)=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"'][^>]+content=[\"']([^\"']*)[\"']",
            "<meta[^>]+content=[\"']([^\"']*)[\"'][^>]+(?:property|name)=[\"']\(NSRegularExpression.escapedPattern(for: property))[\"']"
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: html) {
                let decoded = decodeEntities(match).trimmingCharacters(in: .whitespacesAndNewlines)
                if !decoded.isEmpty { return decoded }
            }
        }
        return nil
    }

    private static func extractTitleTag(_ html: String) -> String? {
        guard let match = firstMatch(pattern: "<title[^>]*>([^<]*)</title>", in: html) else {
            return nil
        }
        let decoded = decodeEntities(match).trimmingCharacters(in: .whitespacesAndNewlines)
        return decoded.isEmpty ? nil : decoded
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
