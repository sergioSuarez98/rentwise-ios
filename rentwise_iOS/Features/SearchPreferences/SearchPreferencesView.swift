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
        .navigationTitle("screen_preferences_title")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("preferences_save") {
                    viewModel.save()
                }
            }
        }
        .alert("preferences_saved_title", isPresented: $showsSavedConfirmation) {
            Button("common_ok", role: .cancel) {}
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
        Section("preferences_section_location") {
            TextField("preferences_field_city", text: $viewModel.city)
            TextField("preferences_field_districts", text: $viewModel.districtsText)
        }
    }

    private var budgetAndSizeSection: some View {
        Section("preferences_section_budget") {
            TextField("preferences_field_maxRent", text: $viewModel.maxMonthlyRentText)
                .keyboardType(.decimalPad)
            Stepper(value: $viewModel.minBedrooms, in: 0...5) {
                Text("preferences_field_minBedrooms \(viewModel.minBedrooms)")
            }
            TextField("preferences_field_minSurface", text: $viewModel.minSurfaceAreaText)
                .keyboardType(.decimalPad)
        }
    }

    private var propertyTypeSection: some View {
        Section("preferences_section_type") {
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
            Toggle("preferences_field_garage", isOn: $viewModel.requiresGarage)
            Toggle("preferences_field_airConditioning", isOn: $viewModel.requiresAirConditioning)
            Picker("preferences_field_pets", selection: $viewModel.petsSelection) {
                Text("preferences_pets_indifferent").tag(SearchPreferencesViewModel.PetsSelection.indifferent)
                Text("preferences_pets_required").tag(SearchPreferencesViewModel.PetsSelection.required)
                Text("preferences_pets_notRequired").tag(SearchPreferencesViewModel.PetsSelection.notRequired)
            }
        } header: {
            Text("preferences_section_mandatory")
        } footer: {
            Text("preferences_section_mandatory_footer")
        }
    }

    private var niceToHaveSection: some View {
        Section("preferences_section_niceToHave") {
            Toggle("preferences_field_terrace", isOn: $viewModel.prefersTerrace)
            Toggle("preferences_field_longTerm", isOn: $viewModel.prefersLongTerm)
        }
    }

    private var notesSection: some View {
        Section("preferences_section_notes") {
            TextField("preferences_field_notes", text: $viewModel.additionalRequirements, axis: .vertical)
                .lineLimit(3...6)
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
