import SwiftUI

struct IdeaCardView: View {
    let idea: DateIdea
    var onFavorite: (() -> Void)?
    var onDelete: (() -> Void)?
    @State private var showDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: idea.category.icon)
                        .font(.system(size: 14))
                        .foregroundColor(.mcPrimary)

                    Text(idea.category.rawValue)
                        .font(AppFont.caption(11))
                        .foregroundColor(.mcTextMuted)
                }

                Spacer()

                HStack(spacing: 12) {
                    // Source badge
                    HStack(spacing: 4) {
                        Image(systemName: idea.source.icon)
                            .font(.system(size: 10))
                        Text(idea.source.rawValue)
                            .font(AppFont.caption(10))
                    }
                    .foregroundColor(sourceColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(sourceColor.opacity(0.12))
                    .clipShape(Capsule())

                    // Favorite button
                    if let onFavorite = onFavorite {
                        Button(action: onFavorite) {
                            Image(systemName: idea.isFavorited ? "heart.fill" : "heart")
                                .font(.system(size: 16))
                                .foregroundColor(idea.isFavorited ? .mcPrimary : .mcTextMuted)
                        }
                    }
                }
            }

            // Title & Description
            Text(idea.title)
                .font(AppFont.label(16))
                .foregroundColor(.mcTextPrimary)

            Text(idea.descriptionText)
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
                .lineLimit(showDetail ? nil : 2)

            // Tags
            if !idea.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(idea.tags, id: \.self) { tag in
                            Text(tag)
                                .font(AppFont.caption(10))
                                .foregroundColor(.mcTextMuted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.mcSurfaceLight)
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            // Meta info
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Image(systemName: "dollarsign.circle")
                        .font(.system(size: 11))
                    Text(idea.estimatedCost.rawValue)
                        .font(AppFont.caption(11))
                }

                HStack(spacing: 4) {
                    Image(systemName: idea.preferredTime.icon)
                        .font(.system(size: 11))
                    Text(idea.preferredTime.rawValue)
                        .font(AppFont.caption(11))
                }

                if let location = idea.locationName {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin")
                            .font(.system(size: 11))
                        Text(location)
                            .font(AppFont.caption(11))
                            .lineLimit(1)
                    }
                }
            }
            .foregroundColor(.mcTextMuted)

            // Expand/collapse detail
            if showDetail {
                if let notes = idea.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Notes")
                            .font(AppFont.label(12))
                            .foregroundColor(.mcTextMuted)
                        Text(notes)
                            .font(AppFont.body(13))
                            .foregroundColor(.mcTextSecondary)
                    }
                    .padding(.top, 4)
                }

                // Delete button
                if let onDelete = onDelete {
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Delete Idea")
                        }
                        .font(AppFont.caption(12))
                        .foregroundColor(.mcError)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.mcError.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
        .cardStyle()
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                showDetail.toggle()
            }
        }
    }

    private var sourceColor: Color {
        switch idea.source {
        case .me: return .mcInfo
        case .partner: return .mcPrimary
        case .ai: return .mcSecondary
        }
    }
}

#Preview {
    let idea = DateIdea(
        title: "Sunset Picnic at the Park",
        descriptionText: "Pack a basket with your favorite cheeses, fruits, and a bottle of wine. Find a scenic hilltop spot and watch the sunset together.",
        category: .outdoors,
        source: .me,
        tags: ["romantic", "outdoors", "food"],
        estimatedCost: .budget,
        preferredTime: .evening,
        locationName: "Hilltop Park"
    )

    return IdeaCardView(idea: idea, onFavorite: {}, onDelete: {})
        .padding()
        .background(Color.mcBackground)
}
