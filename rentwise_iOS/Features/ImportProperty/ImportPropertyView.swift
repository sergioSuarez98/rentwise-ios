import SwiftUI

/// Import sheet: paste a listing URL, best-effort metadata fetch, review
/// the prefilled form and save. The property is created via `save()`, the
/// flow coordinator decides what happens next (open the new detail).
struct ImportPropertyView: View {
    let onComplete: (UUID) -> Void

    @Environment(\.urlImportService) private var importService
    @Environment(\.propertyRepository) private var repository
    @Environment(\.analyticsService) private var analyticsService
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: ImportPropertyViewModel?

    var body: some View {
        NavigationStack {
            form
                .navigationTitle("import.title")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("common.cancel") {
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("import.save") {
                            if let propertyID = viewModel?.save() {
                                onComplete(propertyID)
                            }
                        }
                        .disabled(!(viewModel?.canSave ?? false))
                    }
                }
                .task {
                    if viewModel == nil {
                        viewModel = ImportPropertyViewModel(
                            importService: importService,
                            repository: repository,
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
                Section("import.section.url") {
                    TextField("import.url.label", text: $viewModel.urlText, axis: .vertical)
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
                            Text("import.analyze")
                        }
                    }
                    .disabled(viewModel.isAnalyzing || viewModel.urlText.isEmpty)
                }

                Section("import.section.details") {
                    TextField("import.field.title", text: $viewModel.titleText)
                    TextField("import.field.city", text: $viewModel.cityText)
                    TextField("import.field.rent", text: $viewModel.rentText)
                        .keyboardType(.decimalPad)
                }

                Section {
                    Text("import.hint")
                        .font(.rwMeta)
                        .foregroundStyle(.rwTextSecondary)
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.rwScoreLow)
                    }
                }
            }
        } else {
            ProgressView()
        }
    }
}
