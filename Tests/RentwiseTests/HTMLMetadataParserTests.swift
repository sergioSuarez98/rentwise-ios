import Testing
import Foundation
@testable import rentwise_iOS

/// Unit tests for the pure HTML metadata parser (no network involved).
/// Fixtures mirror real portal pages (Idealista serves og:title + og:image
/// and the price only as visible text; other portals use JSON-LD).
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

    @Test("decodes numeric HTML entities and strips the portal suffix from the title")
    func cleansIdealistaTitle() {
        let html = """
        <meta property="og:title" content="Alquiler de piso en Calle de Hermosilla, Fuente del Berro, Madrid &#8212; idealista">
        """

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.title == "Alquiler de piso en Calle de Hermosilla, Fuente del Berro, Madrid")
    }

    @Test("extracts the price from visible monthly text (1.600 €/mes)")
    func extractsVisibleMonthlyPrice() {
        let html = """
        <html><head><title>Alquiler de piso — idealista</title></head><body>
        <strong class="info-data" itemprop="price">1.600 €/mes</strong>
        </body></html>
        """

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == 1600)
    }

    @Test("extracts plain monthly price without thousands separator (980 €/mes)")
    func extractsPlainMonthlyPrice() {
        let html = "<p>980 €/mes</p>"

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == 980)
    }

    @Test("does not pick surface prices (21,33 €/m²) as rent")
    func ignoresSurfacePrices() {
        let html = "<p>21,33 €/m²</p><p>Fianza: 1.600 €</p>"

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == nil)
    }

    @Test("parses JSON-LD price with Spanish thousands format")
    func parsesJSONLDSpanishPrice() {
        let html = #"{"@type":"Apartment","price":"6.200 €"}"#

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == 6200)
    }

    @Test("parses unquoted JSON-LD price")
    func parsesUnquotedJSONLDPrice() {
        let html = #"{"@type":"Apartment","price":1250}"#

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.monthlyRent == 1250)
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

    @Test("extracts the city from the title (last segment after 'en')")
    func extractsCityFromTitle() {
        let html = """
        <meta property="og:title" content="Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza &#8212; idealista">
        """

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.city == "Zaragoza")
        #expect(draft.title == "Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza")
    }

    @Test("city extraction handles single-segment and non-matching titles")
    func cityExtractionEdgeCases() {
        #expect(HTMLMetadataParser.extractCity(fromTitle: "Alquiler de ático en Madrid") == "Madrid")
        #expect(HTMLMetadataParser.extractCity(fromTitle: "Alquiler de piso en Fuente del Berro, Madrid") == "Madrid")
        #expect(HTMLMetadataParser.extractCity(fromTitle: "Piso reformado") == nil)
        #expect(HTMLMetadataParser.extractCity(fromTitle: nil) == nil)
        #expect(HTMLMetadataParser.extractCity(fromTitle: "Alquiler en ") == nil)
    }

    @Test("empty or hostile HTML yields an empty draft, never throws")
    func emptyHTMLYieldsEmptyDraft() {
        for html in ["", "<html></html>", "<meta property=\"og:title\">", "plain text"] {
            let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)
            #expect(draft.title == nil)
            #expect(draft.monthlyRent == nil)
        }
    }

    // MARK: - Surface

    @Test("extracts surface from JSON-LD floorSize (Idealista style)")
    func surfaceFromJSONLDFloorSize() {
        let html = #"{"@type":"Apartment","floorSize":{"@type":"QuantitativeValue","value":85},"numberOfRooms":3}"#

        let draft = HTMLMetadataParser.parse(html: html, sourceURL: sourceURL)

        #expect(draft.surfaceArea == 85)
        #expect(draft.bedrooms == 3)
    }

    @Test("extracts surface from JSON-LD surfaceArea")
    func surfaceFromJSONLDSurfaceArea() {
        let draft = HTMLMetadataParser.parse(
            html: #"{"@type":"Apartment","surfaceArea":"72"}"#,
            sourceURL: sourceURL
        )

        #expect(draft.surfaceArea == 72)
    }

    @Test("extracts surface from visible text (85 m² / 90 m2)")
    func surfaceFromVisibleText() {
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>85 m² construidos</p>") == 85)
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>90 m2 útiles</p>") == 90)
    }

    @Test("does not pick price-per-m² as surface")
    func ignoresPricePerSquareMeter() {
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>21,33 €/m²</p>") == nil)
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>1.600 €/mes · 21 €/m2</p>") == nil)
    }

    @Test("rejects implausible surface values")
    func rejectsImplausibleSurfaces() {
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>5 m²</p>") == nil)
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>2500 m²</p>") == nil)
        #expect(HTMLMetadataParser.extractSurfaceArea("<p>área total</p>") == nil)
    }

    // MARK: - Bedrooms

    @Test("extracts bedrooms from JSON-LD numberOfRooms variants")
    func bedroomsFromJSONLD() {
        #expect(HTMLMetadataParser.extractBedrooms(#"{"numberOfRooms":3}"#) == 3)
        #expect(HTMLMetadataParser.extractBedrooms(#"{"numberOfRooms":"2"}"#) == 2)
        #expect(HTMLMetadataParser.extractBedrooms(
            #"{"numberOfRooms":{"@type":"QuantitativeValue","value":"4"}}"#
        ) == 4)
        #expect(HTMLMetadataParser.extractBedrooms(#"{"bedrooms":1}"#) == 1)
    }

    @Test("bedrooms stays nil without structured data (visible text too ambiguous)")
    func bedroomsNilWithoutStructuredData() {
        #expect(HTMLMetadataParser.extractBedrooms("<p>3 habitaciones</p>") == nil)
        #expect(HTMLMetadataParser.extractBedrooms(#"{"numberOfRooms":30}"#) == nil)
    }
}
