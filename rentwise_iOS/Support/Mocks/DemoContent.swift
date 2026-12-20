import Foundation

/// Demo dataset for development, previews and demos. Centralized here per
/// repo convention: no screen or test defines its own fixtures.
///
/// In DEBUG builds the app seeds the local store with this dataset when the
/// repository is empty (see `DemoContent.seedIfNeeded`). Release builds start
/// empty.
enum DemoContent {
    /// Deterministic demo properties covering all property types, pipeline
    /// statuses and score tiers.
    static var properties: [Property] {
        [
            make(
                title: "Piso luminoso en Chamberí",
                monthlyRent: 1250, city: "Madrid", district: "Chamberí",
                surfaceArea: 85, bedrooms: 3, bathrooms: 1,
                propertyType: .apartment, hasGarage: true, hasTerrace: false,
                hasAirConditioning: true, hasElevator: true, hasStorageRoom: false,
                isFurnished: true, isRenovated: true, allowsPets: true,
                score: 92, status: .new, imageSeed: "chamberi",
                notes: "Reformado en 2024, muy cerca del metro Iglesia."
            ),
            make(
                title: "Estudio en Malasaña",
                monthlyRent: 980, city: "Madrid", district: "Malasaña",
                surfaceArea: 42, bedrooms: 0, bathrooms: 1,
                propertyType: .studio, hasGarage: false, hasTerrace: false,
                hasAirConditioning: true, allowsPets: nil,
                score: 76, status: .interesting, imageSeed: "malasana"
            ),
            make(
                title: "Ático con terraza en Retiro",
                monthlyRent: 1780, city: "Madrid", district: "Retiro",
                surfaceArea: 110, bedrooms: 3, bathrooms: 2,
                propertyType: .penthouse, hasGarage: true, hasTerrace: true,
                hasAirConditioning: true, hasElevator: true,
                allowsPets: false,
                score: 88, status: .contacted, imageSeed: "retiro",
                notes: "La terraza da al interior, tranquilo."
            ),
            make(
                title: "Piso familiar en Salamanca",
                monthlyRent: 2100, city: "Madrid", district: "Salamanca",
                surfaceArea: 120, bedrooms: 4, bathrooms: 2,
                propertyType: .apartment, hasGarage: true, hasTerrace: false,
                hasAirConditioning: true, hasElevator: nil, isFurnished: false,
                allowsPets: false,
                score: 64, status: .visitScheduled, imageSeed: "salamanca",
                originalURLString: "https://www.idealista.com/inmueble/98123456/"
            ),
            make(
                title: "Casa adosada en Carabanchel",
                monthlyRent: 1450, city: "Madrid", district: "Carabanchel",
                surfaceArea: 140, bedrooms: 4, bathrooms: 2,
                propertyType: .house, hasGarage: true, hasTerrace: true,
                hasAirConditioning: false, hasStorageRoom: true,
                allowsPets: true,
                score: 71, status: .visited, imageSeed: "carabanchel"
            ),
            make(
                title: "Piso económico en Vallecas",
                monthlyRent: 820, city: "Madrid", district: "Puente de Vallecas",
                surfaceArea: 65, bedrooms: 2, bathrooms: 1,
                propertyType: .apartment, hasGarage: false, hasTerrace: false,
                hasAirConditioning: false, allowsPets: true,
                score: 58, status: .new, imageSeed: "vallecas"
            ),
            make(
                title: "Loft industrial en La Latina",
                monthlyRent: 1600, city: "Madrid", district: "La Latina",
                surfaceArea: 90, bedrooms: 1, bathrooms: 1,
                propertyType: .studio, hasGarage: false, hasTerrace: true,
                hasAirConditioning: true, allowsPets: nil,
                score: 83, status: .interesting, imageSeed: "latina",
                notes: "Alturas de 4 metros, mucho carácter."
            ),
            make(
                title: "Piso junto al Parque del Oeste",
                monthlyRent: 1320, city: "Madrid", district: "Moncloa",
                surfaceArea: 78, bedrooms: 2, bathrooms: 1,
                propertyType: .apartment, hasGarage: false, hasTerrace: false,
                hasAirConditioning: true, allowsPets: true,
                score: 79, status: .new, imageSeed: "moncloa"
            ),
            make(
                title: "Dúplex en Hortaleza",
                monthlyRent: 1150, city: "Madrid", district: "Hortaleza",
                surfaceArea: 95, bedrooms: 3, bathrooms: 2,
                propertyType: .apartment, hasGarage: true, hasTerrace: false,
                hasAirConditioning: true, allowsPets: false,
                score: 67, status: .rejected, imageSeed: "hortaleza",
                notes: "Descartado: calefacción eléctrica, factura alta."
            ),
            make(
                title: "Piso de alquiler larga duración en Usera",
                monthlyRent: 890, city: "Madrid", district: "Usera",
                surfaceArea: 70, bedrooms: 2, bathrooms: 1,
                propertyType: .apartment, hasGarage: false, hasTerrace: false,
                hasAirConditioning: false, allowsPets: true,
                score: 61, status: .rented, imageSeed: "usera"
            ),
            make(
                title: "Piso reformado en Tetuán",
                monthlyRent: 1080, city: "Madrid", district: "Tetuán",
                surfaceArea: 72, bedrooms: 2, bathrooms: 1,
                propertyType: .apartment, hasGarage: false, hasTerrace: false,
                hasAirConditioning: true, hasElevator: false, isRenovated: true,
                allowsPets: nil,
                score: 74, status: .new, imageSeed: "tetuan"
            ),
            make(
                title: "Bajo con patio en Arganzuela",
                monthlyRent: 1380, city: "Madrid", district: "Arganzuela",
                surfaceArea: 88, bedrooms: 2, bathrooms: 2,
                propertyType: .apartment, hasGarage: false, hasTerrace: true,
                hasAirConditioning: true, allowsPets: true,
                score: 45, status: .new, imageSeed: "arganzuela",
                notes: "El patio da a la calle, algo ruidoso por las tardes."
            )
        ]
    }

    /// Seeds the local store with the demo dataset when it is empty.
    /// Debug-only: real builds start with an empty feed.
    static func seedIfNeeded(repository: any PropertyRepository) {
        guard let stored = try? repository.fetchAll(), stored.isEmpty else { return }
        for property in properties {
            try? repository.save(property)
        }
    }

    // MARK: - Private

    private static func make(
        title: String,
        monthlyRent: Double,
        city: String,
        district: String,
        surfaceArea: Double,
        bedrooms: Int,
        bathrooms: Int,
        propertyType: PropertyType,
        hasGarage: Bool?,
        hasTerrace: Bool?,
        hasAirConditioning: Bool?,
        hasElevator: Bool? = nil,
        hasStorageRoom: Bool? = nil,
        isFurnished: Bool? = nil,
        isRenovated: Bool? = nil,
        allowsPets: Bool?,
        score: Int,
        status: PropertyStatus,
        imageSeed: String,
        notes: String? = nil,
        originalURLString: String? = nil
    ) -> Property {
        Property(
            title: title,
            monthlyRent: monthlyRent,
            city: city,
            district: district,
            surfaceArea: surfaceArea,
            bedrooms: bedrooms,
            bathrooms: bathrooms,
            propertyType: propertyType,
            hasGarage: hasGarage,
            hasTerrace: hasTerrace,
            hasAirConditioning: hasAirConditioning,
            hasElevator: hasElevator,
            hasStorageRoom: hasStorageRoom,
            isFurnished: isFurnished,
            isRenovated: isRenovated,
            allowsPets: allowsPets,
            source: .demoDataset,
            originalURL: originalURLString.flatMap(URL.init(string:)),
            imageURL: URL(string: "https://picsum.photos/seed/rentwise-\(imageSeed)/800/600"),
            notes: notes,
            isFavorite: false,
            status: status,
            score: score
        )
    }
}
