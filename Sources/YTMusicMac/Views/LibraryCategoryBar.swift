import SwiftUI
import YouTubeMusic

/// Native destinations use the service's dedicated category endpoints. Liked
/// Songs is separate; it is not presented as the account's saved Songs library.
struct LibraryCategoryBar: View {
    let session: AppSession

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(YouTubeMusicClient.LibraryCategory.allCases, id: \.self) { category in
                        categoryChip(category == .all ? .library : .libraryCategory(category),
                                     title: category == .all ? AppLocalization.text("All") : category.title)
                    }
                    categoryChip(.podcastLibrary, title: AppLocalization.text("Podcasts"))
                }
                .padding(4)
            }
            .scrollIndicators(.never)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Library Category")
            if session.destination.libraryCategory != .songs && session.destination != .podcastLibrary {
                HStack {
                    if session.localCollections.activeFilter == nil {
                        TextField("Filter loaded library items", text: Binding(
                            get: { session.libraryFilter }, set: { session.libraryFilter = $0 }))
                            .textFieldStyle(.roundedBorder).frame(maxWidth: 300)
                            .accessibilityLabel("Filter loaded library items by title or subtitle")
                    }
                    Spacer()
                    Picker("Sort Loaded Items", selection: Binding(
                        get: { session.libraryDisplayOrder }, set: { session.libraryDisplayOrder = $0 })) {
                        ForEach(LibraryDisplayOrder.allCases, id: \.self) { order in
                            Text(order.title).tag(order)
                        }
                    }
                    .pickerStyle(.menu)
                    .fixedSize()
                    .help("Sorts loaded library items. Load More adds additional items.")
                }
                Text("Search and sorting apply to loaded items. Load More expands the results.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func categoryChip(_ destination: MusicDestination, title: String) -> some View {
        let selected = session.destination == destination
        let hint = selected && destination != .library
            ? AppLocalization.text("Show all library categories")
            : AppLocalization.text("Shows this category from your YouTube Music library")
        return FilterChip(title: title, hint: hint, isSelected: selected) {
            let target: MusicDestination = selected ? .library : destination
            if target != session.destination { session.navigate(to: target) }
        }
    }
}
