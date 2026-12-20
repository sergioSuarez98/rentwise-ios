import SwiftUI

/// Property detail: photo header, characteristics, pipeline status and
/// favorite action. Navigation is owned by the flow coordinator; this screen
/// only renders state and forwards intents to its view model.
struct PropertyDetailView: View {
    let propertyID: UUID

    @Environment(\.propertyRepository) private var repository
    @Environment(\.searchPreferencesRepository) private var preferencesRepository
    @Environment(\.analyticsService) private var analyticsService
    @State private var viewModel: PropertyDetailViewModel?

    var body: some View {
        content
            .navigationTitle("screen_propertyDetail_title")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if viewModel == nil {
                    viewModel = PropertyDetailViewModel(
                        propertyID: propertyID,
                        repository: repository,
                        preferencesRepository: preferencesRepository,
                        analytics: analyticsService
                    )
                }
                viewModel?.load()
            }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            loadedContent(viewModel)
        } else {
            ProgressView()
        }
    }

    @ViewBuilder
    private func loadedContent(_ viewModel: PropertyDetailViewModel) -> some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case .failed(let message):
            EmptyStateView(
                systemImage: "exclamationmark.triangle",
                title: "feed_error_title",
                message: Text(verbatim: message)
            )
        case .loaded:
            if let data = viewModel.viewData {
                detail(data, viewModel: viewModel)
            }
        }
    }

    private func detail(_ data: PropertyDetailViewData, viewModel: PropertyDetailViewModel) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RWSpacing.l) {
                header(data)
                statusAndFavorite(data, viewModel: viewModel)
                if !data.matchChecks.isEmpty {
                    matchChecklist(data)
                }
                if let summary = data.aiSummary {
                    aiSummarySection(summary)
                }
                characteristics(data)
                if let notes = data.notes {
                    notesSection(notes)
                }
                if let url = data.originalURL {
                    listingLink(url)
                }
            }
            .padding(.horizontal, RWSpacing.l)
            .padding(.vertical, RWSpacing.l)
        }
        .background(.rwSurface)
    }

    // MARK: - Sections

    private func header(_ data: PropertyDetailViewData) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            AsyncImage(url: data.imageURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    Image(systemName: "house")
                        .font(.rwTitle)
                        .foregroundStyle(.rwTextSecondary)
                        .frame(maxWidth: .infinity, minHeight: 180)
                        .background(.rwSurfaceMuted, in: .rect(cornerRadius: RWRadius.card))
                }
            }
            .frame(height: 180)
            .clipShape(.rect(cornerRadius: RWRadius.card))
            .accessibilityHidden(true)

            if let score = data.score {
                ScorePill(score: score)
            }

            Text(data.title)
                .font(.rwHeadline)
                .foregroundStyle(.rwTextPrimary)
            Text(data.priceText)
                .font(.rwPrice)
                .foregroundStyle(.rwTextPrimary)
            Text(data.locationText)
                .font(.rwMeta)
                .foregroundStyle(.rwTextSecondary)
        }
    }

    private func statusAndFavorite(_ data: PropertyDetailViewData, viewModel: PropertyDetailViewModel) -> some View {
        HStack(spacing: RWSpacing.m) {
            Menu {
                ForEach(PropertyStatus.allCases, id: \.self) { status in
                    Button(PropertyDetailViewModel.localizedStatus(status)) {
                        viewModel.setStatus(status)
                    }
                }
            } label: {
                Label(data.statusLabel, systemImage: "arrow.triangle.2.circlepath")
                    .font(.rwLabel)
            }
            .buttonStyle(.bordered)

            Spacer()

            Button {
                viewModel.toggleFavorite()
            } label: {
                Image(systemName: data.isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(data.isFavorite ? Color.rwAccent : Color.rwTextSecondary)
                    .font(.rwTitle)
            }
            .accessibilityLabel(Text(data.isFavorite ? "property_favorite_remove" : "property_favorite_add"))
        }
    }

    /// How each saved criterion fared against this property: ✓ met,
    /// ✗ unmet, ? unknown/undisclosed.
    private func matchChecklist(_ data: PropertyDetailViewData) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            Text("property_detail_section_match")
                .font(.rwSectionTitle)
                .foregroundStyle(.rwTextPrimary)
            ForEach(data.matchChecks, id: \.self) { check in
                HStack {
                    Text(check.label)
                        .font(.rwBody)
                        .foregroundStyle(.rwTextPrimary)
                    Spacer()
                    Image(systemName: Self.systemName(for: check.state))
                        .foregroundStyle(Self.color(for: check.state))
                        .accessibilityLabel(Text(Self.accessibilityLabel(for: check.state)))
                }
            }
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }

    private static func systemName(for state: CriterionState) -> String {
        switch state {
        case .met: "checkmark.circle.fill"
        case .unmet: "xmark.circle.fill"
        case .unknown: "questionmark.circle"
        }
    }

    private static func color(for state: CriterionState) -> Color {
        switch state {
        case .met: .rwScoreGood
        case .unmet: .rwScoreLow
        case .unknown: .rwTextSecondary
        }
    }

    private static func accessibilityLabel(for state: CriterionState) -> String {
        switch state {
        case .met: String(localized: "match_state_met", defaultValue: "Meets the criterion")
        case .unmet: String(localized: "match_state_unmet", defaultValue: "Does not meet the criterion")
        case .unknown: String(localized: "match_state_unknown", defaultValue: "No information")
        }
    }

    /// AI-written explanation of how the property fits the preferences,
    /// stored at import/rescoring time.
    private func aiSummarySection(_ summary: String) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            Label("property_detail_section_analysis", systemImage: "sparkles")
                .font(.rwSectionTitle)
                .foregroundStyle(.rwTextPrimary)
            Text(summary)
                .font(.rwBody)
                .foregroundStyle(.rwTextPrimary)
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }

    private func characteristics(_ data: PropertyDetailViewData) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            Text("property_detail_section_characteristics")
                .font(.rwSectionTitle)
                .foregroundStyle(.rwTextPrimary)
            ForEach(data.characteristics, id: \.label) { characteristic in
                HStack {
                    Text(characteristic.label)
                        .font(.rwBody)
                        .foregroundStyle(.rwTextSecondary)
                    Spacer()
                    Text(characteristic.value)
                        .font(.rwBody)
                        .foregroundStyle(.rwTextPrimary)
                }
            }
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }

    private func notesSection(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            Text("property_detail_section_notes")
                .font(.rwSectionTitle)
                .foregroundStyle(.rwTextPrimary)
            Text(notes)
                .font(.rwBody)
                .foregroundStyle(.rwTextPrimary)
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }

    private func listingLink(_ url: URL) -> some View {
        Link(destination: url) {
            Label("property_detail_openListing", systemImage: "safari")
                .font(.rwLabel)
        }
    }
}
