import Testing
import Foundation
@testable import rentwise_iOS

/// Unit tests for the pure HTML metadata parser (no network involved).
struct HTMLMetadataParserTests {
    private let sourceURL = URL(string: "https://www.example.com/inmueble/123")!

    @Test("parses Open Graph title, image and JSON-LD price")
    func parsesOpenGraphAndJSONLD() {
        let html = """
        <html><head>
        <meta property="og:title" content="Piso en Chamberí &amp; terraza">
        <meta property="og:image" content="https://img.example.com/foto.jpg">
        <script type="application/ld+json">{"@type":"Apartment","price":"1250","currency":"EUR"}</script>
        </head><body></body></html>
        """

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.title == "Piso en Chamberí & terraza")
        #expect(draft.imageURL == URL(string: "https://img.example.com/foto.jpg"))
        #expect(draft.monthlyRent == 1250)
        #expect(draft.originalURL == sourceURL)
    }

    @Test("falls back to the title tag when there is no og:title")
    func fallsBackToTitleTag() {
        let html = "<html><head><title>Piso en Malasaña - Portal Inmobiliario</title></head></html>"

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.title == "Piso en Malasaña - Portal Inmobiliario")
        #expect(draft.monthlyRent == nil)
        #expect(draft.imageURL == nil)
    }

    @Test("handles reversed meta attribute order")
    func handlesReversedAttributeOrder() {
        let html = "<meta content=\"1100\" property=\"product:price:amount\">"

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == 1100)
    }

    @Test("empty or hostile HTML yields an empty draft, never throws")
    func emptyHTMLYieldsEmptyDraft() {
        for html in ["", "<html></html>", "<meta property=\"og:title\">", "plain text"] {            let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)
            #expect(draft.title == nil)
            #expect(draft.monthlyRent == nil)
        }
    }
}
