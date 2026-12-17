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
            "The base URL is not valid."
        case .invalidURL:
            "The request URL could not be built."
        case .transport:
            "A network error occurred. Check your connection."
        case .server(let statusCode):
            "The server returned an error (HTTP \(statusCode))."
        case .decoding:
            "The server response could not be processed."
        case .cancelled:
            "The request was cancelled."
        }
    }
}
