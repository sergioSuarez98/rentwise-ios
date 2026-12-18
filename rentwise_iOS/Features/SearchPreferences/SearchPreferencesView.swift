import SwiftUI

/// Search preferences screen: city, budget, size and requirements,
/// separated into mandatory requirements and nice-to-have preferences.
struct SearchPreferencesView: View {
    @State private var viewModel: SearchPreferencesViewModel
    @State private var showsSavedConfirmation = false

    init(
        repository: any SearchPreferencesRepository,
        analytics: any AnalyticsService
    ) {
        _viewModel = State(initialValue: SearchPreferencesViewModel(repository: repository, analytics: analytics))
    }

    var body: some View {
        Form {
            locationSection
            budgetAndSizeSection
            propertyTypeSection
            mandatorySection
            niceToHaveSection
            notesSection
        }
        .navigationTitle("Preferences")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("preferences.save") {
                    viewModel.save()
                    if viewModel.saveState == .saved {
                        showsSavedConfirmation = true
                    }
                }
            }
        }
        .alert("preferences.saved.title", isPresented: $showsSavedConfirmation) {
            Button("common.ok", role: .cancel) {}
        }
        .task {
            viewModel.loadInitialValues()
        }
        .onChange(of: viewModel.saveState) { _, newValue in
            if case .saved = newValue {
                showsSavedConfirmation = true
            }
        }
    }

    // MARK: Sections

    private var locationSection: some View {
        Section("preferences.section.location") {
            TextField("preferences.field.city", text: $viewModel.city)
            TextField("preferences.field.districts", text: $viewModel.districtsText)
        }
    }

    private var budgetAndSizeSection: some View {
        Section("preferences.section.budget") {
            TextField("preferences.field.maxRent", text: $viewModel.maxMonthlyRentText)
                .keyboardType(.numberPad)
            Stepper(value: $viewModel.minBedrooms, in: 0...5) {
                Text("preferences.field.minBedrooms \(viewModel.minBedrooms)")
            }
            TextField("preferences.field.minSurface", text: $viewModel.minSurfaceAreaText)
                .keyboardType(.numberPad)
        }
    }

    private var propertyTypeSection: some View {
        Section("preferences.section.type") {
            ForEach(PropertyType.allCases, id: \.self) { type in
                Button {
                    if viewModel.selectedPropertyTypes.contains(type) {
                        viewModel.selectedPropertyTypes.remove(type)
                    } else {
                        viewModel.selectedPropertyTypes.insert(type)
                    }
                } label: {
                    HStack {
                        Text(type.localizedName)
                        Spacer()
                        if viewModel.selectedPropertyTypes.contains(type) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.rwAccent)
                        }
                    }
                }
                .foregroundStyle(.rwTextPrimary)
            }
        }
    }

    private var mandatorySection: some View {
        Section {
            Toggle("preferences.field.garage", isOn: $viewModel.requiresGarage)
            Toggle("preferences.field.airConditioning", isOn: $viewModel.requiresAirConditioning)
            Picker("preferences.field.pets", selection: $viewModel.petsSelection) {
                Text("preferences.pets.indifferent").tag(SearchPreferencesViewModel.PetsSelection.indifferent)
                Text("preferences.pets.required").tag(SearchPreferencesViewModel.PetsSelection.required)
            }
        } header: {
            Text("preferences.section.mandatory")
        } footer: {
            Text("preferences.section.mandatory.footer")
        }
    }

    private var niceToHaveSection: some View {
        Section("preferences.section.niceToHave") {
            Toggle("preferences.field.terrace", isOn: $viewModel.prefersTerrace)
            Toggle("preferences.field.longTerm", isOn: $viewModel.prefersLongTerm)
        }
    }

    private var notesSection: some View {
        Section("preferences.section.notes") {
            TextField("preferences.field.notes", text: $viewModel.additionalRequirements, axis: .vertical)
                .lineLimit(3...6)
        }
    }
}

extension PropertyType {
    var localizedName: String {
        switch self {
        case .apartment: String(localized: "property.type.apartment", defaultValue: "Apartment")
        case .house: String(localized: "property.type.house", defaultValue: "House")
        case .studio: String(localized: "property.type.studio", defaultValue: "Studio")
        case .penthouse: String(localized: "property.type.penthouse", defaultValue: "Penthouse")
        }
    }
}

#Preview {
    NavigationStack {
        SearchPreferencesView(
            repository: InMemorySearchPreferencesRepository(),
            analytics: NoopAnalyticsService()
        )
    }
}
