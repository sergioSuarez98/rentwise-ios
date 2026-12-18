import Foundation
import SwiftData

/// Maps between SwiftData entities and pure domain models.
/// Raw-value enums are validated on conversion; unknown values fail loudly
/// rather than silently corrupting domain state.
enum PropertyMapper {
    static func toDomain(_ entity: PropertyEntity) throws -> Property {
        guard let propertyType = PropertyType(rawValue: entity.propertyTypeRaw) else {
            throw PersistenceError.corruptedData("Unknown property type: \(entity.propertyTypeRaw)")
        }
        guard let source = PropertySource(rawValue: entity.sourceRaw) else {
            throw PersistenceError.corruptedData("Unknown property source: \(entity.sourceRaw)")
        }
        guard let status = PropertyStatus(rawValue: entity.statusRaw) else {
            throw PersistenceError.corruptedData("Unknown property status: \(entity.statusRaw)")
        }

        return Property(
            id: entity.id,
            title: entity.title,
            monthlyRent: entity.monthlyRent,
            city: entity.city,
            district: entity.district,
            address: entity.address,
            surfaceArea: entity.surfaceArea,
            bedrooms: entity.bedrooms,
            bathrooms: entity.bathrooms,
            propertyType: propertyType,
            hasGarage: entity.hasGarage,
            hasTerrace: entity.hasTerrace,
            hasAirConditioning: entity.hasAirConditioning,
            allowsPets: entity.allowsPetsRaw.map { $0 == "true" },
            isLongTermRental: entity.isLongTermRental,
            source: source,
            originalURL: entity.originalURLString.flatMap(URL.init(string:)),
            imageURL: entity.imageURLString.flatMap(URL.init(string:)),
            notes: entity.notes,
            isFavorite: entity.isFavorite,
            status: status,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    static func toEntity(_ model: Property) -> PropertyEntity {
        PropertyEntity(
            id: model.id,
            title: model.title,
            monthlyRent: model.monthlyRent,
            city: model.city,
            district: model.district,
            address: model.address,
            surfaceArea: model.surfaceArea,
            bedrooms: model.bedrooms,
            bathrooms: model.bathrooms,
            propertyTypeRaw: model.propertyType.rawValue,
            hasGarage: model.hasGarage,
            hasTerrace: model.hasTerrace,
            hasAirConditioning: model.hasAirConditioning,
            allowsPetsRaw: model.allowsPets.map { $0 ? "true" : "false" },
            isLongTermRental: model.isLongTermRental,
            sourceRaw: model.source.rawValue,
            originalURLString: model.originalURL?.absoluteString,
            imageURLString: model.imageURL?.absoluteString,
            notes: model.notes,
            isFavorite: model.isFavorite,
            statusRaw: model.status.rawValue,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt
        )
    }
}

enum SearchPreferencesMapper {
    private static let petsRequiredRaw = "true"

    static func toDomain(_ entity: SearchPreferencesEntity) -> SearchPreferences {
        SearchPreferences(
            city: entity.city,
            preferredDistricts: entity.preferredDistricts,
            maxMonthlyRent: entity.maxMonthlyRent,
            minBedrooms: entity.minBedrooms,
            minSurfaceArea: entity.minSurfaceArea,
            propertyTypes: Set(entity.propertyTypesRaw.compactMap(PropertyType.init(rawValue:))),
            requiresGarage: entity.requiresGarage,
            requiresAirConditioning: entity.requiresAirConditioning,
            petsRequired: entity.petsRequiredRaw.map { $0 == petsRequiredRaw },
            prefersTerrace: entity.prefersTerrace,
            prefersLongTerm: entity.prefersLongTerm,
            additionalRequirements: entity.additionalRequirements
        )
    }

    static func toEntity(_ model: SearchPreferences, existing: SearchPreferencesEntity? = nil) -> SearchPreferencesEntity {
        let entity = existing ?? SearchPreferencesEntity(
            city: "",
            preferredDistricts: [],
            maxMonthlyRent: nil,
            minBedrooms: 0,
            minSurfaceArea: nil,
            propertyTypesRaw: [],
            requiresGarage: false,
            requiresAirConditioning: false,
            petsRequiredRaw: nil,
            prefersTerrace: false,
            prefersLongTerm: false,
            additionalRequirements: ""
        )
        entity.city = model.city
        entity.preferredDistricts = model.preferredDistricts
        entity.maxMonthlyRent = model.maxMonthlyRent
        entity.minBedrooms = model.minBedrooms
        entity.minSurfaceArea = model.minSurfaceArea
        entity.propertyTypesRaw = model.propertyTypes.map(\.rawValue).sorted()
        entity.requiresGarage = model.requiresGarage
        entity.requiresAirConditioning = model.requiresAirConditioning
        entity.petsRequiredRaw = model.petsRequired.map { $0 ? petsRequiredRaw : "false" }
        entity.prefersTerrace = model.prefersTerrace
        entity.prefersLongTerm = model.prefersLongTerm
        entity.additionalRequirements = model.additionalRequirements
        return entity
    }
}

/// Errors raised when persisted data cannot be mapped back to the domain.
enum PersistenceError: Error, LocalizedError {
    case corruptedData(String)
    case propertyNotFound(id: UUID)

    var errorDescription: String? {
        switch self {
        case .corruptedData(let detail):
            String(localized: "persistence.error.corrupted",
                   defaultValue: "Stored data is corrupted (\(detail)).")
        case .propertyNotFound(let id):
            String(localized: "persistence.error.notFound",
                   defaultValue: "Property not found (\(id.uuidString)).")
        }
    }
}
