import SwiftUI

/// Import sheet: paste a listing URL, best-effort metadata fetch plus AI
/// enrichment, review the prefilled form and save. The property is created
/// via `save()`, the flow coordinator decides what happens next (open the
/// new detail).
struct ImportPropertyView: View {
    let onComplete: (UUID) -> Void

    @Environment(\.urlImportService) private var importService
    @Environment(\.aiProvider) private var aiProvider
    @Environment(\.propertyRepository) private var repository
    @Environment(\.searchPreferencesRepository) private var preferencesRepository
    @Environment(\.analyticsService) private var analyticsService
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: ImportPropertyViewModel?

    var body: some View {
        NavigationStack {
            form
                .navigationTitle("import_title")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("common_cancel") {
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task {
                                if let propertyID = await viewModel?.save() {
                                    onComplete(propertyID)
                                }
                            }
                        } label: {
                            if viewModel?.isSaving == true {
                                ProgressView()
                            } else {
                                Text("import_save")
                            }
                        }
                        .disabled(!(viewModel?.canSave ?? false) || viewModel?.isSaving == true)
                    }
                }
                .task {
                    if viewModel == nil {
                        viewModel = ImportPropertyViewModel(
                            importService: importService,
                            aiProvider: aiProvider,
                            repository: repository,
                            preferencesRepository: preferencesRepository,
                            analytics: analyticsService
                        )
                    }
                }
        }
    }

    @ViewBuilder
    private var form: some View {
        if let viewModel {
            @Bindable var viewModel = viewModel

            Form {
                Section("import_section_url") {
                    TextField("import_url_label", text: $viewModel.urlText, axis: .vertical)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .lineLimit(1...3)
                        .onChange(of: viewModel.urlText) {
                            viewModel.urlTextChanged()
                        }
                    if let imageURL = viewModel.imageURL {
                        AsyncImage(url: imageURL) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(height: 120)
                        .clipShape(.rect(cornerRadius: RWRadius.badge))
                        .accessibilityHidden(true)
                    }
                    Button {
                        Task {
                            await viewModel.analyzeURL()
                        }
                    } label: {
                        if viewModel.isAnalyzing {
                            ProgressView()
                        } else {
                            Text("import_analyze")
                        }
                    }
                    .disabled(viewModel.isAnalyzing || viewModel.urlText.isEmpty)
                    if let errorMessage = viewModel.errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .font(.rwMeta)
                            .foregroundStyle(.rwScoreLow)
                    }
                }

                Section("import_section_details") {
                    TextField("import_field_title", text: $viewModel.titleText)
                    TextField("import_field_city", text: $viewModel.cityText)
                    TextField("import_field_rent", text: $viewModel.rentText)
                        .keyboardType(.decimalPad)
                    TextField("import_field_surface", text: $viewModel.surfaceAreaText)
                        .keyboardType(.decimalPad)
                    TextField("import_field_bedrooms", text: $viewModel.bedroomsText)
                        .keyboardType(.numberPad)
                }

                if !viewModel.detectedFeatures.isEmpty {
                    detectedFeaturesSection(viewModel.detectedFeatures)
                }

                Section {
                    Text("import_hint")
                        .font(.rwMeta)
                        .foregroundStyle(.rwTextSecondary)
                }
            }
        } else {
            ProgressView()
        }
    }

    /// AI-detected characteristics from the listing text. They have no form
    /// fields (tri-state values, reviewed later in the detail checklist).
    private func detectedFeaturesSection(_ features: [(key: FeatureRequirementKey, value: Bool)]) -> some View {
        Section {
            ForEach(features, id: \.key) { feature in
                HStack {
                    Text(feature.key.localizedName)
                        .font(.rwBody)
                        .foregroundStyle(.rwTextPrimary)
                    Spacer()
                    Text(feature.value ? "common_yes" : "common_no")
                        .font(.rwBody)
                        .foregroundStyle(feature.value ? .rwScoreGood : .rwScoreLow)
                }
            }
            Text("import_features_hint")
                .font(.rwMeta)
                .foregroundStyle(.rwTextSecondary)
        } header: {
            Text("import_section_features")
        }
    }
}
