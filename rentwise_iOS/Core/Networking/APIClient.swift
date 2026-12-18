import Foundation

/// Lightweight URLSession client with async/await, unified error handling
/// and response logging. Request interceptors can add headers or retries.
struct APIClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Performs a request and decodes the response into `Response`.
    func request<Response: Decodable>(
        _ endpoint: APIEndpoint,
        baseURL: URL,
        decoder: JSONDecoder = .init()
    ) async throws -> Response {
        let urlRequest = try endpoint.urlRequest(baseURL: baseURL)
        RWLog.debug(RWLog.network, "\(endpoint.method.rawValue) \(urlRequest.url?.absoluteString ?? "")")

        do {
            let (data, response) = try await session.data(for: urlRequest)
            try Self.validate(response: response)
            return try decoder.decode(Response.self, from: data)
        } catch let error as NetworkError {
            throw error
        } catch let error as URLError where error.code == .cancelled {
            throw NetworkError.cancelled
        } catch let error as DecodingError {
            throw NetworkError.decoding(error)
        } catch {
            throw NetworkError.transport(error)
        }
    }

    private static func validate(response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NetworkError.server(statusCode: httpResponse.statusCode)
        }
    }
}
