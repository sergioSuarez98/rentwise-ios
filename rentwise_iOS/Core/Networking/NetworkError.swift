import Foundation

/// Unified networking errors, independent of URLSession specifics.
enum NetworkError: Error, LocalizedError {
    case invalidBaseURL(URL)
    case invalidURL(String)
    case transport(Error)
    case server(statusCode: Int)
    case decoding(Error)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            String(localized: "network.error.invalidBaseURL",
                   defaultValue: "The base URL is not valid.")
        case .invalidURL:
            String(localized: "network.error.invalidURL",
                   defaultValue: "The request URL could not be built.")
        case .transport:
            String(localized: "network.error.transport",
                   defaultValue: "A network error occurred. Check your connection.")
        case .server(let statusCode):
            String(localized: "network.error.server",
                   defaultValue: "The server returned an error (HTTP \(statusCode)).")
        case .decoding:
            String(localized: "network.error.decoding",
                   defaultValue: "The server response could not be processed.")
        case .cancelled:
            String(localized: "network.error.cancelled",
                   defaultValue: "The request was cancelled.")
        }
    }
}
