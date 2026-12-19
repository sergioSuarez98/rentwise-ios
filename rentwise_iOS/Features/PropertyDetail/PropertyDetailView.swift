import SwiftUI

/// Property detail: photo header, characteristics, pipeline status and
/// favorite action. Navigation is owned by the flow coordinator; this screen
/// only renders state and forwards intents to its view model.
struct PropertyDetailView: View {
    let propertyID: UUID

    @Environment(\.propertyRepository) private var repository
    @Environment(\.analyticsService) private var analyticsService
    @State private var viewModel: PropertyDetailViewModel?

    var body: some View {
        content
            .navigationTitle("screen.propertyDetail.title")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if viewModel == nil {
                    viewModel = PropertyDetailViewModel(
                        propertyID: propertyID,
                        repository: repository,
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
                title: "feed.error.title",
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
                        .font(.rwScreenTitle)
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
                .font(.rwTitle)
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
            .accessibilityLabel(Text(data.isFavorite ? "property.favorite.remove" : "property.favorite.add"))
        }
    }

    private func characteristics(_ data: PropertyDetailViewData) -> some View {
        VStack(alignment: .leading, spacing: RWSpacing.s) {
            Text("property.detail.section.characteristics")
                .font(.rwTitle)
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
            Text("property.detail.section.notes")
                .font(.rwTitle)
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
            Label("property.detail.openListing", systemImage: "safari")
                .font(.rwLabel)
        }
    }
}
