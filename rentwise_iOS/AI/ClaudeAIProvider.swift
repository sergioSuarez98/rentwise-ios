import Foundation

/// Real AI adapter backed by the Anthropic Messages API (Claude Haiku by
/// default, configurable). Selected at the composition root when
/// `AIProviderType = claude_haiku` and an API key is configured
/// (`AI_API_KEY` in the gitignored `Secrets.xcconfig`).
///
/// Both capabilities use structured outputs (`output_config.format` with a
/// JSON schema), so the response is guaranteed to match the expected shape.
/// The system prompt (instructions + preferences) is prompt-cached: when the
/// feed is re-scored after a preference change, the cacheable prefix is
/// identical across listings and only the listing block varies.
struct ClaudeAIProvider: AIProvider {
    private let apiKey: String
    private let model: String
    private let client: APIClient
    private let baseURL: URL
    private let apiVersion = "2026-10-21"

    init(
        apiKey: String,
        model: String = "claude-haiku-5-5",
        client: APIClient = APIClient(),
        baseURL: URL = URL(string: "https://api.anthropic.com")!
    ) {
        self.apiKey = apiKey
        self.model = model
        self.client = client
        self.baseURL = baseURL
    }

    // MARK: - AIProvider

    func analyze(_ property: Property, preferences: SearchPreferences) async throws -> AIAnalysis {
        let system = Self.analysisSystemPrompt(preferences: preferences, languageCode: Self.interfaceLanguageCode())
        let listing = Self.describe(property)
        let output: AnalysisOutput = try await send(
            system: system,
            userMessage: "<listing>\n\(listing)\n</listing>",
            schema: Self.analysisSchema,
            maxTokens: 500
        )
        return AIAnalysis(score: min(100, max(0, output.score)), summary: output.summary)
    }

    func enrich(_ draft: PropertyDraft, pageText: String?) async throws -> PropertyDraft {
        guard let pageText, !pageText.isEmpty else { return draft }
        let system = """
        You extract structured facts from Spanish rental-listing text. \
        For every feature return true, false, or null when the text does not \
        disclose it — never guess. Return the district only when the text \
        names it explicitly. For property_type return exactly one of: \
        apartment, house, studio, penthouse (or null when unclear). \
        Respond only with the requested JSON.
        """
        var titleLine = ""
        if let title = draft.title {
            titleLine = "Listing title: \(title)\n\n"
        }
        let extracted: EnrichmentOutput = try await send(
            system: system,
            userMessage: "\(titleLine)<listing>\n\(pageText)\n</listing>",
            schema: Self.enrichmentSchema,
            maxTokens: 500
        )

        var result = draft
        // Only fill unknown fields: parsed values always win.
        if result.district == nil, let district = extracted.district, !district.isEmpty {
            result.district = district
        }
        if result.bathrooms == nil, let bathrooms = extracted.bathrooms, (0...20).contains(bathrooms) {
            result.bathrooms = bathrooms
        }
        if result.propertyType == nil, let raw = extracted.propertyType,
           let type = PropertyType(rawValue: raw) {
            result.propertyType = type
        }
        if result.allowsPets == nil {
            result.allowsPets = extracted.allowsPets
        }
        for key in FeatureRequirementKey.allCases where result.value(for: key) == nil {
            result.setValue(extracted.value(for: key), for: key)
        }
        return result
    }

    // MARK: - Request / response

    private func send<Output: Decodable>(
        system: String,
        userMessage: String,
        schema: JSONSchema,
        maxTokens: Int
    ) async throws -> Output {
        let request = MessagesRequest(
            model: model,
            maxTokens: maxTokens,
            system: [SystemBlock(text: system)],
            messages: [Message(role: "user", content: userMessage)],
            outputConfig: OutputConfig(format: Format(type: "json_schema", schema: schema))
        )
        let endpoint = APIEndpoint(
            path: "/v1/messages",
            method: .post,
            headers: [
                "content-type": "application/json",
                "x-api-key": apiKey,
                "anthropic-version": apiVersion,
            ],
            body: try JSONEncoder().encode(request)
        )
        let response: MessagesResponse = try await client.request(endpoint, baseURL: baseURL)
        guard response.stopReason == nil || response.stopReason == "end_turn" else {
            throw AIProviderError.unusableOutput
        }
        guard let text = response.content.first(where: { $0.type == "text" })?.text else {
            throw AIProviderError.invalidResponse
        }
        guard let data = text.data(using: .utf8) else {
            throw AIProviderError.invalidResponse
        }
        return try JSONDecoder().decode(Output.self, from: data)
    }

    // MARK: - Prompts

    private static func interfaceLanguageCode() -> String {
        Locale.current.language.languageCode?.identifier ?? "es"
    }

    /// Cached system block: instructions + preferences. Stable across the
    /// listings of a re-scoring batch, which is what makes prompt caching
    /// effective.
    private static func analysisSystemPrompt(preferences: SearchPreferences, languageCode: String) -> String {
        """
        You are a rental-listing analyst for the Spanish rental market. Given \
        a listing and the user's search preferences, produce:
        1. "score": how well the listing fits the preferences, 0–100. Weigh \
        every expressed preference: budget, size, location, type, pets and \
        features. A preference the listing does not disclose counts for half \
        credit, not zero.
        2. "summary": a brief explanation (1–3 sentences, no markdown) of \
        what matches and what does not. Be concrete: name the criterion and \
        the numbers (e.g. "supera el presupuesto en 50 €").

        The user's search preferences, constant across listings, are:
        <preferences>
        \(describe(preferences))
        </preferences>

        Write the summary in the language with ISO code "\(languageCode)".
        """
    }

    private static func describe(_ preferences: SearchPreferences) -> String {
        var lines: [String] = []
        if !preferences.city.isEmpty { lines.append("City: \(preferences.city)") }
        if !preferences.preferredDistricts.isEmpty {
            lines.append("Preferred districts (non-gating): \(preferences.preferredDistricts.joined(separator: ", "))")
        }
        if let maxRent = preferences.maxMonthlyRent { lines.append("Max monthly rent: €\(Int(maxRent))") }
        if preferences.minBedrooms > 0 { lines.append("Min bedrooms: \(preferences.minBedrooms)") }
        if let surface = preferences.minSurfaceArea { lines.append("Min surface: \(Int(surface)) m²") }
        if !preferences.propertyTypes.isEmpty {
            lines.append("Accepted types: \(preferences.propertyTypes.map(\.rawValue).sorted().joined(separator: ", "))")
        }
        let requirements = FeatureRequirementKey.allCases.compactMap { key -> String? in
            let requirement = preferences.requirement(for: key)
            guard requirement != .indifferent else { return nil }
            return "\(key.rawValue): \(requirement.rawValue)"
        }
        if !requirements.isEmpty { lines.append("Feature requirements:\n" + requirements.joined(separator: "\n")) }
        if let pets = preferences.petsRequired {
            lines.append("Pets: \(pets ? "must be allowed" : "must not be allowed")")
        }
        if !preferences.additionalRequirements.isEmpty {
            lines.append("Additional requirements (free text): \(preferences.additionalRequirements)")
        }
        return lines.joined(separator: "\n")
    }

    private static func describe(_ property: Property) -> String {
        var lines: [String] = [
            "Title: \(property.title)",
            "Monthly rent: €\(Int(property.monthlyRent))",
            "City: \(property.city.isEmpty ? "unknown" : property.city)",
        ]
        if let district = property.district, !district.isEmpty { lines.append("District: \(district)") }
        if let surface = property.surfaceArea { lines.append("Surface: \(Int(surface)) m²") }
        if let bedrooms = property.bedrooms { lines.append("Bedrooms: \(bedrooms)") }
        if let bathrooms = property.bathrooms { lines.append("Bathrooms: \(bathrooms)") }
        lines.append("Type: \(property.propertyType.rawValue)")
        let features = FeatureRequirementKey.allCases.compactMap { key -> String? in
            guard let value = property.value(for: key) else { return nil }
            return "\(key.rawValue)=\(value)"
        }
        lines.append("Disclosed features: \(features.isEmpty ? "none" : features.joined(separator: ", "))")
        if let pets = property.allowsPets { lines.append("Pets allowed: \(pets)") }
        if let longTerm = property.isLongTermRental { lines.append("Long-term rental: \(longTerm)") }
        return lines.joined(separator: "\n")
    }

    // MARK: - JSON schemas

    // Note: the API rejects `minimum`/`maximum` on integer properties; the
    // 0–100 range is enforced by the prompt and clamped when parsing.
    private static let analysisSchema = JSONSchema(
        type: "object",
        properties: [
            "score": PropertySchema(type: .single("integer")),
            "summary": PropertySchema(type: .single("string")),
        ],
        required: ["score", "summary"],
        additionalProperties: false
    )

    private static let enrichmentSchema = JSONSchema(
        type: "object",
        properties: [
            "garage": PropertySchema(type: .multiple(["boolean", "null"])),
            "elevator": PropertySchema(type: .multiple(["boolean", "null"])),
            "storage_room": PropertySchema(type: .multiple(["boolean", "null"])),
            "air_conditioning": PropertySchema(type: .multiple(["boolean", "null"])),
            "terrace": PropertySchema(type: .multiple(["boolean", "null"])),
            "furnished": PropertySchema(type: .multiple(["boolean", "null"])),
            "renovated": PropertySchema(type: .multiple(["boolean", "null"])),
            "long_term": PropertySchema(type: .multiple(["boolean", "null"])),
            "allows_pets": PropertySchema(type: .multiple(["boolean", "null"])),
            "district": PropertySchema(type: .multiple(["string", "null"])),
            "bathrooms": PropertySchema(type: .multiple(["integer", "null"])),
            "property_type": PropertySchema(type: .multiple(["string", "null"])),
        ],
        required: [
            "garage", "elevator", "storage_room", "air_conditioning", "terrace",
            "furnished", "renovated", "long_term", "allows_pets",
            "district", "bathrooms", "property_type",
        ],
        additionalProperties: false
    )
}

// MARK: - Wire types (Anthropic Messages API)

private struct MessagesRequest: Encodable {
    let model: String
    let maxTokens: Int
    let system: [SystemBlock]
    let messages: [Message]
    let outputConfig: OutputConfig

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system
        case messages
        case outputConfig = "output_config"
    }
}

private struct SystemBlock: Encodable {
    let type = "text"
    let text: String
    let cacheControl: CacheControl

    init(text: String) {
        self.text = text
        self.cacheControl = CacheControl()
    }

    enum CodingKeys: String, CodingKey {
        case type, text
        case cacheControl = "cache_control"
    }
}

private struct CacheControl: Encodable {
    let type = "ephemeral"
}

private struct Message: Encodable {
    let role: String
    let content: String
}

private struct OutputConfig: Encodable {
    let format: Format
}

private struct Format: Encodable {
    let type: String
    let schema: JSONSchema
}

/// Minimal JSON Schema subset covering the schemas this adapter sends.
struct JSONSchema: Encodable {
    let type: String
    let properties: [String: PropertySchema]?
    let required: [String]?
    let additionalProperties: Bool?

    init(type: String, properties: [String: PropertySchema]? = nil, required: [String]? = nil, additionalProperties: Bool? = nil) {
        self.type = type
        self.properties = properties
        self.required = required
        self.additionalProperties = additionalProperties
    }
}

struct PropertySchema: Encodable {
    /// JSON Schema allows `"type"` as a single string or an array (used for
    /// nullable leaves like `["boolean", "null"]`).
    enum SchemaType: Encodable {
        case single(String)
        case multiple([String])

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .single(let value): try container.encode(value)
            case .multiple(let values): try container.encode(values)
            }
        }
    }

    let type: SchemaType

    init(type: SchemaType) {
        self.type = type
    }
}

private struct MessagesResponse: Decodable {
    struct ContentBlock: Decodable {
        let type: String
        let text: String?
    }

    let content: [ContentBlock]
    let stopReason: String?

    enum CodingKeys: String, CodingKey {
        case content
        case stopReason = "stop_reason"
    }
}

// MARK: - Structured outputs

private struct AnalysisOutput: Decodable {
    let score: Int
    let summary: String?
}

private struct EnrichmentOutput: Decodable {
    let garage: Bool?
    let elevator: Bool?
    let storageRoom: Bool?
    let airConditioning: Bool?
    let terrace: Bool?
    let furnished: Bool?
    let renovated: Bool?
    let longTerm: Bool?
    let allowsPets: Bool?
    let district: String?
    let bathrooms: Int?
    let propertyType: String?

    enum CodingKeys: String, CodingKey {
        case garage, elevator, terrace, furnished, renovated, district, bathrooms
        case storageRoom = "storage_room"
        case airConditioning = "air_conditioning"
        case longTerm = "long_term"
        case allowsPets = "allows_pets"
        case propertyType = "property_type"
    }

    func value(for key: FeatureRequirementKey) -> Bool? {
        switch key {
        case .garage: garage
        case .elevator: elevator
        case .storageRoom: storageRoom
        case .airConditioning: airConditioning
        case .terrace: terrace
        case .furnished: furnished
        case .renovated: renovated
        case .longTerm: longTerm
        }
    }
}
