import Testing
import Foundation
@testable import rentwise_iOS

/// Intercepts URLSession traffic so the Claude adapter is tested against
/// canned responses — the API is never called from tests.
final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?
    nonisolated(unsafe) static var lastRequestBody: Data?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lastRequestBody = Self.readBody(from: request)
        guard let handler = Self.handler, let (status, data) = try? handler(request) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let response = HTTPURLResponse(
            url: request.url ?? URL(string: "https://api.anthropic.com")!,
            statusCode: status,
            httpVersion: nil,
            headerFields: ["content-type": "application/json"]
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    /// Reads the request body through the body stream (httpBody is not
    /// populated inside URLProtocol).
    private static func readBody(from request: URLRequest) -> Data? {
        guard let stream = request.httpBodyStream else { return request.httpBody }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            guard read > 0 else { break }
            data.append(buffer, count: read)
        }
        return data
    }
}

@MainActor
@Suite(.serialized)
struct ClaudeAIProviderTests {
    private let preferences = SearchPreferences(maxMonthlyRent: 1200)

    private func makeProvider() -> ClaudeAIProvider {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return ClaudeAIProvider(
            apiKey: "test-key",
            client: APIClient(session: URLSession(configuration: configuration))
        )
    }

    private func makeProperty() -> Property {
        Property(title: "Piso en Chamberí", monthlyRent: 1000, city: "Madrid")
    }

    private func analysisResponse(score: Int, summary: String, stopReason: String = "end_turn") -> Data {
        let text = #"{"score": \#(score), "summary": "\#(summary)"}"#
        let payload: [String: Any] = [
            "content": [["type": "text", "text": text]],
            "stop_reason": stopReason,
        ]
        return try! JSONSerialization.data(withJSONObject: payload)
    }

    @Test("analyze sends the request to the Messages API with structured output")
    func analyzeSendsWellFormedRequest() async throws {
        StubURLProtocol.handler = { _ in
            (200, analysisResponse(score: 84, summary: "Encaja"))
        }
        defer { StubURLProtocol.handler = nil }

        let analysis = try await makeProvider().analyze(makeProperty(), preferences: preferences)

        #expect(analysis.score == 84)
        #expect(analysis.summary == "Encaja")
        #expect(StubURLProtocol.lastRequestBody != nil)
    }

    @Test("analyze request targets the Messages API with key, version and JSON schema")
    func analyzeRequestShape() async throws {
        var capturedURL: URL?
        var capturedHeaders: [String: String] = [:]
        StubURLProtocol.handler = { request in
            capturedURL = request.url
            capturedHeaders = request.allHTTPHeaderFields ?? [:]
            return (200, analysisResponse(score: 84, summary: "Encaja"))
        }
        defer { StubURLProtocol.handler = nil }

        _ = try await makeProvider().analyze(makeProperty(), preferences: preferences)

        #expect(capturedURL?.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(capturedHeaders["x-api-key"] == "test-key")
        #expect(capturedHeaders["anthropic-version"] == "2026-10-21")

        let body = try #require(StubURLProtocol.lastRequestBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == "claude-haiku-5-5")
        #expect(json["max_tokens"] as? Int == 500)
        let outputConfig = try #require(json["output_config"] as? [String: Any])
        let format = try #require(outputConfig["format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema")
        let schema = try #require(format["schema"] as? [String: Any])
        let properties = try #require(schema["properties"] as? [String: Any])
        #expect(properties["score"] != nil)
        #expect(properties["summary"] != nil)
        // Prompt caching: the system block carries a cache_control marker.
        let system = try #require(json["system"] as? [[String: Any]])
        #expect(system.first?["cache_control"] != nil)
    }

    @Test("analyze throws on a non-end_turn stop reason")
    func analyzeThrowsOnRefusal() async {
        StubURLProtocol.handler = { _ in
            (200, analysisResponse(score: 84, summary: "Encaja", stopReason: "max_tokens"))
        }
        defer { StubURLProtocol.handler = nil }

        do {
            _ = try await makeProvider().analyze(makeProperty(), preferences: preferences)
            Issue.record("Expected an error")
        } catch {
            #expect(error is AIProviderError)
        }
    }

    @Test("analyze maps HTTP errors to NetworkError.server")
    func analyzeMapsHTTPErrors() async {
        StubURLProtocol.handler = { _ in (401, #"{"error": {"message": "invalid key"}}"#.data(using: .utf8)!) }
        defer { StubURLProtocol.handler = nil }

        do {
            _ = try await makeProvider().analyze(makeProperty(), preferences: preferences)
            Issue.record("Expected an error")
        } catch let error as NetworkError {
            guard case .server(let statusCode) = error else {
                Issue.record("Expected .server, got \(error)")
                return
            }
            #expect(statusCode == 401)
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }
    }

    @Test("enrich fills unknown draft fields from the extracted values")
    func enrichFillsUnknownFields() async throws {
        StubURLProtocol.handler = { _ in
            let text = """
            {"garage": true, "elevator": false, "storage_room": null, "air_conditioning": true, \
            "terrace": null, "furnished": true, "renovated": null, "long_term": true, \
            "allows_pets": false, "district": "Chamberí", "bathrooms": 2, "property_type": "apartment"}
            """
            let payload: [String: Any] = [
                "content": [["type": "text", "text": text]],
                "stop_reason": "end_turn",
            ]
            return (200, try JSONSerialization.data(withJSONObject: payload))
        }
        defer { StubURLProtocol.handler = nil }

        var draft = PropertyDraft(title: "Piso en Chamberí")
        draft.hasTerrace = true // already parsed: must survive

        let enriched = try await makeProvider().enrich(draft, pageText: "Piso con ascensor nuevo")

        #expect(enriched.hasGarage == true)
        #expect(enriched.hasElevator == false)
        #expect(enriched.hasAirConditioning == true)
        #expect(enriched.isFurnished == true)
        #expect(enriched.isLongTermRental == true)
        #expect(enriched.allowsPets == false)
        #expect(enriched.district == "Chamberí")
        #expect(enriched.bathrooms == 2)
        #expect(enriched.propertyType == .apartment)
        #expect(enriched.hasTerrace == true) // parsed value kept
        #expect(enriched.hasStorageRoom == nil) // null → unknown
    }

    @Test("enrich without page text returns the draft untouched")
    func enrichWithoutPageText() async throws {
        StubURLProtocol.handler = { _ in
            Issue.record("The provider must not call the API without listing text")
            return (200, Data())
        }
        defer { StubURLProtocol.handler = nil }

        let draft = PropertyDraft(title: "Piso")

        let enriched = try await makeProvider().enrich(draft, pageText: nil)

        #expect(enriched == draft)
    }
}
