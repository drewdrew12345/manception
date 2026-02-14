import SwiftUI
import SwiftData

struct IdeasFeedView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DateIdea.createdAt, order: .reverse) private var allIdeas: [DateIdea]
    @State private var viewModel = IdeasViewModel()
    @State private var selectedCategory: InterestCategory?
    @State private var selectedSource: IdeaSource?
    @State private var searchText = ""
    @State private var showAISuggestions = false

    var filteredIdeas: [DateIdea] {
        var result = allIdeas
        if let cat = selectedCategory {
            result = result.filter { $0.category == cat }
        }
        if let source = selectedSource {
            result = result.filter { $0.source == source }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.descriptionText.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Filter chips
                    filterSection

                    // Source filter
                    sourceFilterSection

                    // AI suggestions banner
                    aiSuggestionBanner

                    // Ideas list
                    if filteredIdeas.isEmpty {
                        emptyState
                    } else {
                        ideasList
                    }

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Color.mcBackground)
            .searchable(text: $searchText, prompt: "Search ideas...")
            .navigationTitle("Ideas")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            viewModel.ideas = allIdeas
                            await viewModel.fetchAISuggestions(profile: profile)
                            showAISuggestions = viewModel.showAISuggestions
                        }
                    } label: {
                        Image(systemName: "sparkle")
                            .foregroundColor(.mcSecondary)
                    }
                }
            }
            .sheet(isPresented: $showAISuggestions) {
                AISuggestionsSheet(
                    suggestions: viewModel.aiSuggestions,
                    onAddIdea: { suggestion in
                        viewModel.addAISuggestionAsIdea(suggestion, modelContext: modelContext, profile: profile)
                    }
                )
            }
        }
    }

    // MARK: - Filters

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "All",
                    isSelected: selectedCategory == nil,
                    onTap: { selectedCategory = nil }
                )

                ForEach(InterestCategory.allCases) { category in
                    FilterChip(
                        title: category.rawValue,
                        icon: category.icon,
                        isSelected: selectedCategory == category,
                        onTap: {
                            selectedCategory = selectedCategory == category ? nil : category
                        }
                    )
                }
            }
        }
    }

    private var sourceFilterSection: some View {
        HStack(spacing: 8) {
            ForEach(IdeaSource.allCases, id: \.rawValue) { source in
                Button {
                    selectedSource = selectedSource == source ? nil : source
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: source.icon)
                            .font(.system(size: 12))
                        Text(source.rawValue)
                            .font(AppFont.caption(12))
                    }
                    .foregroundColor(selectedSource == source ? .white : .mcTextSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule().fill(
                            selectedSource == source ? Color.mcPrimary.opacity(0.6) : Color.mcSurfaceLight
                        )
                    )
                }
            }
            Spacer()
        }
    }

    // MARK: - AI Banner

    private var aiSuggestionBanner: some View {
        Group {
            if allIdeas.count >= 3 {
                Button {
                    Task {
                        viewModel.ideas = allIdeas
                        await viewModel.fetchAISuggestions(profile: profile)
                        showAISuggestions = viewModel.showAISuggestions
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 20))
                            .foregroundColor(.mcSecondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Get AI Ideas")
                                .font(AppFont.label(14))
                                .foregroundColor(.mcTextPrimary)
                            Text("Based on your interests")
                                .font(AppFont.caption(11))
                                .foregroundColor(.mcTextMuted)
                        }

                        Spacer()

                        if viewModel.isLoadingAISuggestions {
                            ProgressView()
                                .tint(.mcSecondary)
                        } else {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14))
                                .foregroundColor(.mcTextMuted)
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.mcSecondary.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.mcSecondary.opacity(0.2), lineWidth: 1)
                            )
                    )
                }
                .disabled(viewModel.isLoadingAISuggestions)
            }
        }
    }

    // MARK: - Ideas List

    private var ideasList: some View {
        LazyVStack(spacing: 12) {
            ForEach(filteredIdeas) { idea in
                IdeaCardView(
                    idea: idea,
                    onFavorite: {
                        idea.isFavorited.toggle()
                        try? modelContext.save()
                    },
                    onDelete: {
                        modelContext.delete(idea)
                        try? modelContext.save()
                    }
                )
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "lightbulb")
                .font(.system(size: 48))
                .foregroundColor(.mcTextMuted)

            Text("No ideas yet")
                .font(AppFont.heading())
                .foregroundColor(.mcTextPrimary)

            Text("Tap the + button to share your first date idea,\nor ask AI for suggestions")
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    var icon: String?
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 11))
                }
                Text(title)
                    .font(AppFont.caption(12))
                    .lineLimit(1)
            }
            .foregroundColor(isSelected ? .white : .mcTextSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(isSelected ? Color.mcPrimary : Color.mcSurfaceLight)
            )
            .overlay(
                Capsule().stroke(
                    isSelected ? Color.clear : Color.white.opacity(0.06),
                    lineWidth: 1
                )
            )
        }
    }
}

// MARK: - AI Suggestions Sheet

struct AISuggestionsSheet: View {
    let suggestions: [IdeaSuggestion]
    let onAddIdea: (IdeaSuggestion) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var addedIds: Set<UUID> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(suggestions) { suggestion in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: suggestion.category.icon)
                                    .foregroundColor(.mcPrimary)
                                Text(suggestion.title)
                                    .font(AppFont.label())
                                    .foregroundColor(.mcTextPrimary)
                                Spacer()
                                Text(suggestion.estimatedCost.rawValue)
                                    .font(AppFont.caption())
                                    .foregroundColor(.mcAccent)
                            }

                            Text(suggestion.description)
                                .font(AppFont.body(14))
                                .foregroundColor(.mcTextSecondary)

                            if !suggestion.whyItWorks.isEmpty {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkle")
                                        .font(.system(size: 10))
                                        .foregroundColor(.mcSecondary)
                                    Text(suggestion.whyItWorks)
                                        .font(AppFont.caption(12))
                                        .foregroundColor(.mcSecondary)
                                }
                            }

                            HStack {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(suggestion.tags, id: \.self) { tag in
                                            Text(tag)
                                                .font(AppFont.caption(10))
                                                .foregroundColor(.mcTextMuted)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color.mcSurfaceLight)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }

                                Spacer()

                                Button {
                                    onAddIdea(suggestion)
                                    addedIds.insert(suggestion.id)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: addedIds.contains(suggestion.id) ? "checkmark" : "plus")
                                        Text(addedIds.contains(suggestion.id) ? "Added" : "Add")
                                    }
                                    .font(AppFont.label(12))
                                    .foregroundColor(addedIds.contains(suggestion.id) ? .mcSuccess : .mcPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule().fill(
                                            addedIds.contains(suggestion.id) ? Color.mcSuccess.opacity(0.15) : Color.mcPrimary.opacity(0.15)
                                        )
                                    )
                                }
                                .disabled(addedIds.contains(suggestion.id))
                            }
                        }
                        .cardStyle()
                    }
                }
                .padding(20)
            }
            .background(Color.mcBackground)
            .navigationTitle("AI Suggestions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.mcPrimary)
                }
            }
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, DateIdea.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan")
    container.mainContext.insert(profile)

    return IdeasFeedView(profile: profile)
        .modelContainer(container)
}
