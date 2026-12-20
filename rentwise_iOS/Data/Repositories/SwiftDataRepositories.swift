import Foundation
import SwiftData

/// SwiftData-backed implementation of `PropertyRepository`.
@MainActor
struct SwiftDataPropertyRepository: PropertyRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAll() throws -> [Property] {
        let descriptor = FetchDescriptor<PropertyEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { try PropertyMapper.toDomain($0) }
    }

    func fetchFavorites() throws -> [Property] {
        let descriptor = FetchDescriptor<PropertyEntity>(
            predicate: #Predicate { $0.isFavorite },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { try PropertyMapper.toDomain($0) }
    }

    func fetch(id: UUID) throws -> Property? {
        var descriptor = FetchDescriptor<PropertyEntity>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first.map { try PropertyMapper.toDomain($0) }
    }

    func save(_ property: Property) throws {
        let id = property.id
        var descriptor = FetchDescriptor<PropertyEntity>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            existing.title = property.title
            existing.monthlyRent = property.monthlyRent
            existing.city = property.city
            existing.district = property.district
            existing.address = property.address
            existing.surfaceArea = property.surfaceArea
            existing.bedrooms = property.bedrooms
            existing.bathrooms = property.bathrooms
            existing.propertyTypeRaw = property.propertyType.rawValue
            existing.hasGarageRaw = TriStateRaw.value(for: property.hasGarage)
            existing.hasTerraceRaw = TriStateRaw.value(for: property.hasTerrace)
            existing.hasAirConditioningRaw = TriStateRaw.value(for: property.hasAirConditioning)
            existing.hasElevatorRaw = TriStateRaw.value(for: property.hasElevator)
            existing.hasStorageRoomRaw = TriStateRaw.value(for: property.hasStorageRoom)
            existing.isFurnishedRaw = TriStateRaw.value(for: property.isFurnished)
            existing.isRenovatedRaw = TriStateRaw.value(for: property.isRenovated)
            existing.allowsPetsRaw = TriStateRaw.value(for: property.allowsPets)
            existing.isLongTermRentalRaw = TriStateRaw.value(for: property.isLongTermRental)
            existing.sourceRaw = property.source.rawValue
            existing.originalURLString = property.originalURL?.absoluteString
            existing.imageURLString = property.imageURL?.absoluteString
            existing.notes = property.notes
            existing.isFavorite = property.isFavorite
            existing.statusRaw = property.status.rawValue
            existing.score = property.score
            existing.aiSummary = property.aiSummary
            existing.updatedAt = property.updatedAt
        } else {
            modelContext.insert(PropertyMapper.toEntity(property))
        }
        try modelContext.save()
    }

    func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<PropertyEntity>(
            predicate: #Predicate { $0.id == id }
        )
        for entity in try modelContext.fetch(descriptor) {
            modelContext.delete(entity)
        }
        try modelContext.save()
    }
}

/// SwiftData-backed implementation of `SearchPreferencesRepository`.
/// Preferences are stored as a single row.
@MainActor
struct SwiftDataSearchPreferencesRepository: SearchPreferencesRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func load() throws -> SearchPreferences? {
        let descriptor = FetchDescriptor<SearchPreferencesEntity>()
        guard let entity = try modelContext.fetch(descriptor).first else { return nil }
        return try SearchPreferencesMapper.toDomain(entity)
    }

    func save(_ preferences: SearchPreferences) throws {
        let descriptor = FetchDescriptor<SearchPreferencesEntity>()
        let existing = try modelContext.fetch(descriptor).first
        let entity = SearchPreferencesMapper.toEntity(preferences, existing: existing)
        if existing == nil {
            modelContext.insert(entity)
        }
        try modelContext.save()
    }
}
