import MusicCore
import SwiftUI
import YouTubeMusic

struct MusicContentView: View {
    @Bindable var session: AppSession
    let presentEditor: (LibraryEditorRequest) -> Void

    private var usesTrackList: Bool {
        switch session.destination {
        case .likedSongs, .savedEpisodes, .libraryCategory(.songs): true
        case .uploads(.songs): true
        case let .collection(value): value.isUploaded || value.kind != .artist
        case let .browse(reference): reference.kind == .playlist
        default: false
        }
    }

    private var showsResultGrid: Bool {
        switch session.destination {
        case .search: session.searchFilter != .all
        case .librarySearch: true
        case let .browse(reference): reference.kind == .discography
        default: false
        }
    }

    private var showsSortedLibrary: Bool {
        session.destination.libraryCategory != nil && (session.libraryDisplayOrder != .serviceOrder ||
            !session.libraryFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    var body: some View {
        VStack(spacing: 0) {
            if session.destination.isUploadDestination { UploadBrowserControls(session: session); Divider() }
            content
        }
        .background { MusicSurface(.canvas) }
    }

    private var content: some View {
        Group {
            if session.isLoading && session.page == nil {
                ProgressView("Loading \(session.destination.title.lowercased())…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let page = session.page {
                if session.destination == .library, let filter = session.localCollections.activeFilter {
                    LocalLibraryFilterResultsView(session: session, page: page, filter: filter)
                } else if usesTrackList {
                    CollectionTracksView(session: session, page: page, presentEditor: presentEditor)
                } else {
                    shelves(page)
                }
            } else {
                unavailable
            }
        }
        // Outside the page content, so the filters stay in place (and keep focus) while results load.
        .safeAreaInset(edge: .top, spacing: 0) {
            if session.destination.isSearchDestination {
                VStack(spacing: 0) {
                    SearchFilterBar(session: session)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 8)
                    Divider()
                }
                .background(.bar)
            } else if session.destination.libraryCategory != nil || session.destination == .podcastLibrary {
                VStack(spacing: 0) {
                    LibraryCategoryBar(session: session)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 8)
                    Divider()
                }
                .background(.bar)
            } else if showsDiscoveryCategories {
                VStack(spacing: 0) {
                    DiscoveryCategoryBar(session: session)
                        .padding(.horizontal, 28).padding(.vertical, 8)
                    Divider()
                }
                .background(.bar)
            }
        }
        .background { MusicSurface(.canvas) }
    }

    private var showsDiscoveryCategories: Bool {
        switch session.destination {
        case .explore, .discovery, .chartCountry: true
        default: false
        }
    }

    private func shelves(_ page: MusicPage) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(session.destination.title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                        if case let .search(query, _) = session.destination {
                            Text("Results for “\(query)”").foregroundStyle(.secondary)
                        } else if case let .librarySearch(query, _) = session.destination {
                            Text("Your library matching “\(query)”").foregroundStyle(.secondary)
                        } else if session.destination == .history {
                            Text("Listening history from your YouTube Music account")
                                .font(.subheadline).foregroundStyle(.secondary)
                        } else if case let .uploadSearch(query) = session.destination {
                            Text("Uploads matching “\(query)”").foregroundStyle(.secondary)
                        } else if !page.title.isEmpty && page.title != session.destination.title {
                            Text(page.title).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    CollectionLibraryActions(session: session, page: page)
                    if session.remoteLibraryEditingEnabled,
                       session.destination.libraryCategory == .all || session.destination.libraryCategory == .playlists {
                        Button("New Playlist", systemImage: "plus") { presentEditor(.createPlaylist(tracks: [])) }
                            .labelStyle(.iconOnly).buttonStyle(.borderless).help("New Playlist")
                            .disabled(session.isEditingLibrary)
                    }
                    Button("Refresh", systemImage: "arrow.clockwise", action: session.reload)
                        .labelStyle(.iconOnly).buttonStyle(.borderless).help("Refresh this page")
                }
                if session.destination == .home, let feature = homeFeature(in: page) {
                    SleeveHeader(artworkURL: feature.artworkURL) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(feature.kind == .album ? "Album" : "Playlist").font(.subheadline).foregroundStyle(.secondary)
                            Text(feature.title).font(.system(.largeTitle, design: .serif).weight(.medium))
                                .lineLimit(3).accessibilityAddTraits(.isHeader)
                            if let subtitle = feature.subtitle { Text(subtitle).foregroundStyle(.secondary).lineLimit(2) }
                            Button("Open", systemImage: "arrow.right") { session.activate(.collection(feature)) }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                }
                ArtistAboutButton(session: session)
                UnavailableMusicNotice(page: page)
                if page.sections.isEmpty && page.items.isEmpty {
                    if case let .search(query, _) = session.destination {
                        ContentUnavailableView.search(text: query)
                            .frame(maxWidth: .infinity, minHeight: 240)
                    } else if case let .librarySearch(query, _) = session.destination {
                        ContentUnavailableView.search(text: query).frame(maxWidth: .infinity, minHeight: 240)
                    } else {
                        ContentUnavailableView("Nothing Here Yet", systemImage: "music.note.list",
                                               description: Text("Try another page or search for something to play."))
                            .frame(maxWidth: .infinity, minHeight: 240)
                    }
                }
                if showsSortedLibrary, !page.items.isEmpty,
                   LibraryDisplayOrder.filtered(page.items, matching: session.libraryFilter).isEmpty {
                    ContentUnavailableView.search(text: session.libraryFilter)
                        .frame(maxWidth: .infinity, minHeight: 180)
                }
                ForEach(Array((showsResultGrid || showsSortedLibrary ? [] : page.sections).enumerated()), id: \.offset) { _, section in
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            if !section.title.isEmpty {
                                Text(section.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                            }
                            Spacer()
                            if let reference = section.browseReference {
                                Button("See All") { session.navigate(to: .browse(reference)) }
                                    .buttonStyle(.borderless)
                                    .accessibilityLabel("See all \(section.title)")
                            }
                        }
                        results(section.items, horizontal: true)
                    }
                }
                if (showsResultGrid || showsSortedLibrary || page.sections.isEmpty) && !page.items.isEmpty {
                    let items = showsSortedLibrary
                        ? session.libraryDisplayOrder.sorted(LibraryDisplayOrder.filtered(page.items, matching: session.libraryFilter))
                        : page.items
                    results(items, horizontal: false)
                }
                PaginationView(session: session)
            }
            .padding(28)
        }
    }

    @ViewBuilder private func results(_ items: [MusicItem], horizontal: Bool) -> some View {
        let rows = session.destination.prefersTrackRows && items.allSatisfy { item in
            if case .track = item { return true }
            return false
        }
        let content = ForEach(Array(items.enumerated()), id: \.offset) { _, item in
            MusicCard(item: item, session: session, presentEditor: presentEditor, compact: rows)
        }
        if rows {
            LazyVStack(spacing: 3) { content }
        } else if horizontal {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 20) { content }.padding(.bottom, 6)
            }
            .scrollIndicators(.automatic)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 176, maximum: 220), spacing: 20)],
                      alignment: .leading, spacing: 26) { content }
        }
    }

    private func homeFeature(in page: MusicPage) -> MusicCollection? {
        func cover(_ item: MusicItem) -> MusicCollection? {
            guard case let .collection(value) = item, value.kind == .album || value.kind == .playlist,
                  value.artworkURL != nil else { return nil }
            return value
        }
        return page.sections.lazy.flatMap(\.items).compactMap(cover).first ?? page.items.lazy.compactMap(cover).first
    }

    private var unavailable: some View {
        VStack(spacing: 18) {
            ContentUnavailableView {
                Label(session.account.isSignedIn ? "Couldn't Load Music" : "Listen with YouTube Music",
                      systemImage: session.account.isSignedIn ? "wifi.exclamationmark" : "music.note")
            } description: {
                Text(session.pageError ?? AppLocalization.text("Browse music, bring your library, and keep listening on your Mac."))
                    .frame(maxWidth: 390)
            } actions: {
                if !session.account.isSignedIn {
                    Button("Sign In", action: session.openAccount).buttonStyle(.borderedProminent)
                }
                Button("Try Again", action: session.reload)
                if session.currentTrack != nil {
                    Button("Open Web Player") { session.showsWebPlayer = true }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private extension MusicDestination {
    var prefersTrackRows: Bool {
        switch self {
        case .history, .search, .librarySearch: true
        case let .collection(collection): collection.kind == .artist
        case let .browse(reference): reference.kind == .artist
        default: false
        }
    }
}

private struct MusicCard: View {
    let item: MusicItem
    let session: AppSession
    let presentEditor: (LibraryEditorRequest) -> Void
    var compact = false
    @State private var isHovered = false
    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var isArtist: Bool {
        if case let .collection(value) = item { value.kind == .artist } else { false }
    }

    var body: some View {
        if compact, case let .track(track) = item {
            HStack(spacing: 10) {
                primaryButton
                Menu { menuActions } label: { Image(systemName: "ellipsis.circle") }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel("Actions for \(track.title)")
                    .help("Song Actions")
            }
        } else {
            primaryButton
        }
    }

    private var primaryButton: some View {
        Button { session.activate(item) } label: {
            if compact, case let .track(track) = item {
                HStack(spacing: 12) {
                    ArtworkView(url: artworkURL, size: 40, videoID: trackID)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text(track.title).font(.headline).lineLimit(1)
                            ExplicitContentBadge(track: track)
                            ContentOriginBadge(isUploaded: isUploaded)
                        }
                        let kind = track.contentKind == .podcastEpisode ? AppLocalization.text("Episode") : nil
                        Text([kind, track.artist, track.album].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    if let duration = track.duration {
                        Text(playbackTime(duration)).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4).contentShape(Rectangle())
            } else {
                cardLabel
            }
        }
        .buttonStyle(.plain)
        .focused($isFocused)
        .overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color(nsColor: .windowBackgroundColor), lineWidth: 4)
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(Color(nsColor: .keyboardFocusIndicatorColor), lineWidth: 2)
                    }
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .modifier(SongDragSource(tracks: { if case let .track(track) = item { [track] } else { [] } }(),
                                 scope: session.libraryEditingScope))
        .onHover { isHovered = $0 }
        .help([item.title, item.subtitle].compactMap { $0 }.joined(separator: " — "))
        .accessibilityLabel([item.title, item.subtitle, explicitLabel].compactMap { $0 }.joined(separator: ", "))
        .accessibilityValue(compact ? rowDetails : "")
        .accessibilityHint(isTrack ? "Play song" : "Open collection")
        .accessibilityActions {
            if case let .track(track) = item {
                Button("Play Next") { session.playNext([track]) }
                Button("Add to Queue") { session.addToQueue([track]) }
                if track.isCatalogSong { Button("Start Radio") { session.startRadio(from: track) } }
                LibraryTrackActions(session: session, tracks: [track], presentEditor: presentEditor,
                                    showsSeparator: false)
                TrackMetadataActions(track: track, session: session)
            } else if case let .collection(collection) = item, !collection.isUploaded && collection.kind != .podcast && collection.radioPlaylistID != nil {
                Button("Start Radio") { session.startRadio(from: collection) }
            }
        }
        .contextMenu { menuActions }
    }

    private var cardLabel: some View {
        VStack(alignment: .leading, spacing: 9) {
            ArtworkView(url: artworkURL, isArtist: isArtist, videoID: trackID)
                .overlay(alignment: .bottomTrailing) {
                    if isHovered || isFocused {
                        Image(systemName: isTrack ? "play.fill" : "arrow.up.forward")
                            .font(.body.weight(.semibold))
                            .frame(width: 32, height: 32)
                            .background {
                                if reduceTransparency { Circle().fill(Color(nsColor: .windowBackgroundColor)) }
                                else { Circle().fill(.regularMaterial) }
                            }
                            .padding(9)
                            .accessibilityHidden(true)
                    }
                }
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(item.title).font(.headline).lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if case let .track(track) = item { ExplicitContentBadge(track: track) }
            }
            ContentOriginBadge(isUploaded: isUploaded)
            if case let .collection(value) = item, value.kind == .podcast { Text("Podcast").font(.caption).foregroundStyle(.secondary) }
            if case let .track(track) = item, track.contentKind == .podcastEpisode { Text("Episode").font(.caption).foregroundStyle(.secondary) }
            Text(item.subtitle ?? (isArtist ? AppLocalization.text("Artist") : ""))
                .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(width: 176, alignment: .topLeading)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var menuActions: some View {
        Button(isTrack ? "Play" : "Open") { session.activate(item) }
        if case let .track(track) = item {
            Button("Play Next") { session.playNext([track]) }
            Button("Add to Queue") { session.addToQueue([track]) }
            if track.isCatalogSong { Button("Start Radio") { session.startRadio(from: track) } }
            LibraryTrackActions(session: session, tracks: [track], presentEditor: presentEditor)
            TrackMetadataActions(track: track, session: session)
            MusicLinkActions(track: track)
        } else if case let .collection(collection) = item {
            MusicLinkActions(collection: collection)
            LocalCollectionActions(session: session, collection: collection)
            if !collection.isUploaded && collection.kind != .podcast && collection.radioPlaylistID != nil {
                Button("Start Radio") { session.startRadio(from: collection) }
            }
        }
    }

    private var isTrack: Bool { if case .track = item { true } else { false } }
    private var rowDetails: String {
        guard case let .track(track) = item else { return "" }
        let kind = track.contentKind == .podcastEpisode ? AppLocalization.text("Episode") : nil
        return [kind, track.album, track.duration.map(playbackTime)].compactMap { $0 }.joined(separator: ", ")
    }
    private var isUploaded: Bool {
        switch item {
        case let .track(track): track.origin == .upload
        case let .collection(collection): collection.isUploaded
        case .browse: false
        }
    }
    private var trackID: String? { if case let .track(track) = item { track.remoteArtworkVideoID } else { nil } }
    private var artworkURL: URL? { if case let .track(track) = item { track.remoteArtworkURL } else { item.artworkURL } }
    private var explicitLabel: String? {
        if case let .track(track) = item, track.isExplicit == true { AppLocalization.text("Explicit content") } else { nil }
    }
}

private struct CollectionTracksView: View {
    @Bindable var session: AppSession
    let page: MusicPage
    let presentEditor: (LibraryEditorRequest) -> Void
    @State private var selection: Set<Int> = []
    @State private var showsDescription = false
    @State private var presentedContributors: PlaylistContributorsPresentation?

    @AppStorage private var layout: PlaylistLayout

    init(session: AppSession, page: MusicPage, presentEditor: @escaping (LibraryEditorRequest) -> Void) {
        self.session = session
        self.page = page
        self.presentEditor = presentEditor
        _layout = AppStorage(wrappedValue: .sleeve, PlaylistLayout.preferenceKey, store: session.preferences)
    }

    private typealias Row = CollectionDisplayRow
    private var allTracks: [Track] { CollectionPresentation.tracks(in: page) }
    private var rows: [Row] {
        CollectionPresentation.rows(in: page, matching: session.collectionFilter, order: session.collectionDisplayOrder)
    }
    private var selectedTracks: [Track] { rows.filter { selection.contains($0.id) }.map(\.track) }

    var body: some View {
        VStack(spacing: 0) {
            if isPlaylist {
                Picker("Playlist view", selection: $layout) {
                    Text("Sleeve").tag(PlaylistLayout.sleeve)
                    Text("Track Index").tag(PlaylistLayout.tracks)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 200)
                .onChange(of: layout) { if layout == .tracks { session.showsQueue = true } }
                .padding(.vertical, 8)
            }
            if isPlaylist && layout == .sleeve {
                sleeve
            } else {
                trackIndex
            }
        }
        .onChange(of: session.collectionFilter) { selection.removeAll() }
        .onChange(of: session.destination) { selection.removeAll(); showsDescription = false; presentedContributors = nil }
        .onChange(of: session.accountGeneration) { showsDescription = false; presentedContributors = nil }
        .onChange(of: page.collectionHeader) { presentedContributors = nil }
        .onChange(of: session.collectionDisplayOrder) { selection.removeAll() }
    }

    private var playlistArtwork: URL? {
        if case let .collection(value) = session.destination { return value.artworkURL }
        return nil
    }

    private var sleeve: some View {
        GeometryReader { content in
            let compact = content.size.height < 550
            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 12 : 24) {
                    SleeveHeader(artworkURL: playlistArtwork ?? allTracks.first?.remoteArtworkURL,
                                 videoID: playlistArtwork == nil ? allTracks.first?.remoteArtworkVideoID : nil, compact: compact) {
                        VStack(alignment: .leading, spacing: compact ? 6 : 12) {
                            Text("Playlist").font(.subheadline).foregroundStyle(.secondary)
                            collectionHeading
                            ViewThatFits(in: .horizontal) {
                                collectionButtonRow(compact: false)
                                collectionButtonRow(compact: true)
                            }
                            .disabled(session.isLoadingMore || session.collectionPlayback.isLoading)
                        }
                    }
                    CollectionPlaybackStatus(session: session)
                    PlaylistAlbumShelf(tracks: allTracks, width: content.size.width - 44, session: session) { title in
                        session.collectionFilter = title
                        layout = .tracks
                    }
                    PaginationView(session: session)
                }.padding(compact ? 14 : 22).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var trackIndex: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .bottom, spacing: 20) {
                        if case let .collection(value) = session.destination {
                            ArtworkView(url: value.artworkURL, size: 92)
                        }
                        collectionHeading.frame(minWidth: 220, alignment: .leading)
                        Spacer(minLength: 0)
                    }
                    collectionHeading.frame(maxWidth: .infinity, alignment: .leading)
                }
                ViewThatFits(in: .horizontal) {
                    collectionButtonRow(compact: false)
                    collectionButtonRow(compact: true)
                }
                .disabled(session.isLoadingMore || session.collectionPlayback.isLoading)
                CollectionPlaybackStatus(session: session)
                HStack {
                    TextField("Filter loaded songs", text: $session.collectionFilter)
                        .textFieldStyle(.roundedBorder).frame(maxWidth: 290)
                        .accessibilityLabel("Filter loaded songs by title, artist, or album")
                    if !session.collectionFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Menu("Loaded Matches") {
                            Button("Play Loaded Matches") { session.playTracks(session.visibleTracks) }
                            Button("Add Loaded Matches to Queue") { session.addToQueue(session.visibleTracks) }
                        }
                        .disabled(rows.isEmpty)
                        .help("Use matching songs from the pages already loaded")
                    }
                    Spacer()
                    Picker("Sort Loaded Songs", selection: $session.collectionDisplayOrder) {
                        ForEach(CollectionDisplayOrder.allCases, id: \.self) { order in Text(order.title).tag(order) }
                    }
                    .pickerStyle(.menu).labelsHidden().fixedSize()
                    .help("Sorts loaded songs. Play All uses service order.")
                    Menu {
                        Button("Play Selected") { session.playTracks(selectedTracks) }
                        Button("Play Selected Next") { session.playNext(selectedTracks) }
                        Button("Add Selected to Queue") { session.addToQueue(selectedTracks) }
                        LibraryTrackActions(session: session, tracks: selectedTracks, presentEditor: presentEditor)
                        removalAction(for: selection)
                        reorderActions(for: selection)
                    } label: {
                        Label("Selected Songs", systemImage: "ellipsis.circle")
                    }
                    .labelStyle(.iconOnly).menuStyle(.borderlessButton).fixedSize()
                    .disabled(selection.isEmpty).help("Actions for selected songs")
                }
                if page.continuation != nil {
                    Text("Filtering searches the \(allTracks.count) loaded songs. Whole-collection actions include the remaining pages.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            GeometryReader { detail in
                trackTable(wide: detail.size.width >= 610)
                    .accessibilityLabel("Songs in \(session.destination.title)")
                    .contextMenu(forSelectionType: Int.self) { ids in
                        let tracks = rows.filter { ids.contains($0.id) }.map(\.track)
                        if !tracks.isEmpty {
                            songActions(for: tracks, ids: ids)
                        }
                    } primaryAction: { ids in
                        if let first = rows.firstIndex(where: { ids.contains($0.id) }) {
                            session.playTracks(rows.map(\.track), startingAt: first)
                        }
                    }
                    .overlay {
                        if rows.isEmpty {
                            ContentUnavailableView(session.collectionFilter.isEmpty ? "No Songs Yet" : "No Matching Songs",
                                systemImage: "music.note.list",
                                description: Text(session.collectionFilter.isEmpty ? "This collection has no songs to show." : "Try a different title, artist, or album."))
                        }
                    }
            }
            if !selection.isEmpty {
                HStack {
                    Text("\(selection.count) selected").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Play Next", systemImage: "text.insert") { session.playNext(selectedTracks) }
                    Button("Add to Queue", systemImage: "text.append") { session.addToQueue(selectedTracks) }
                }.buttonStyle(.borderless).padding(.horizontal, 16).padding(.vertical, 6)
            }
            PaginationView(session: session).padding(6)
        }
    }

    @ViewBuilder private func trackTable(wide: Bool) -> some View {
        let currentID = session.currentTrack?.id
        if wide {
            Table(rows, selection: $selection) {
                TableColumn("Title") { row in trackCell(row, compact: false, currentID: currentID) }.width(min: 145, ideal: 260)
                TableColumn("Artist") { Text($0.track.artist).lineLimit(1) }.width(min: 95, ideal: 150)
                TableColumn("Album") { Text($0.track.album ?? "—").foregroundStyle(.secondary).lineLimit(1) }
                    .width(min: 90, ideal: 145)
                TableColumn("Time") { row in durationCell(row) }.width(50)
                TableColumn("Actions") { row in rowActionsMenu(row) }.width(60)
            }
        } else {
            Table(rows, selection: $selection) {
                TableColumn("Title") { row in trackCell(row, compact: true, currentID: currentID) }.width(min: 120, ideal: 260)
                TableColumn("Time") { row in durationCell(row) }.width(50)
                TableColumn("Actions") { row in rowActionsMenu(row) }.width(60)
            }
        }
    }

    private func rowActionsMenu(_ row: Row) -> some View {
        Menu { songActions(for: [row.track], ids: [row.id]) } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .accessibilityLabel("Actions for \(row.track.title)")
        .help("Song Actions")
    }

    private func durationCell(_ row: Row) -> some View {
        Text(row.track.duration.map(playbackTime) ?? "—").monospacedDigit().foregroundStyle(.secondary)
    }

    private func trackCell(_ row: Row, compact: Bool, currentID: String?) -> some View {
        HStack(spacing: 10) {
            if row.track.id == currentID {
                Image(systemName: session.player.isPlaying ? "waveform" : "pause.fill")
                    .frame(width: 25).accessibilityLabel("Current song")
            } else {
                Text(verbatim: String(row.id + 1)).font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary).frame(width: 25)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(row.track.title).fontWeight(.medium).lineLimit(1)
                    ExplicitContentBadge(track: row.track)
                }
                ContentOriginBadge(isUploaded: row.track.origin == .upload)
                if let episode = row.track.episode {
                    Text(episode.publishedText ?? AppLocalization.text("Episode")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                if compact { Text(row.track.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
        .modifier(SongDragSource(tracks: selection.contains(row.id) ? selectedTracks : [row.track],
                                 scope: session.libraryEditingScope))
        .accessibilityElement(children: .combine)
        .help("\(row.track.title) — \(row.track.artist)")
        .accessibilityActions {
            Button("Play") { session.play(row.track) }
            Button("Play Next") { session.playNext([row.track]) }
            Button("Add to Queue") { session.addToQueue([row.track]) }
            if row.track.isCatalogSong { Button("Start Radio") { session.startRadio(from: row.track) } }
            TrackRatingActions(session: session, track: row.track)
            TrackMetadataActions(track: row.track, session: session)
            reorderActions(for: [row.id])
        }
    }

    @ViewBuilder private func songActions(for tracks: [Track], ids: Set<Int>) -> some View {
        Button("Play") { session.playTracks(tracks) }
        Button("Play Next") { session.playNext(tracks) }
        Button("Add to Queue") { session.addToQueue(tracks) }
        if tracks.count == 1, let track = tracks.first, track.isCatalogSong {
            Button("Start Radio") { session.startRadio(from: track) }
        }
        LibraryTrackActions(session: session, tracks: tracks, presentEditor: presentEditor)
        if tracks.count == 1, let track = tracks.first {
            TrackMetadataActions(track: track, session: session)
            MusicLinkActions(track: track)
        }
        removalAction(for: ids)
        reorderActions(for: ids)
    }

    private var canQueueCollection: Bool { !allTracks.isEmpty || page.continuation != nil }

    private func collectionButtonRow(compact: Bool) -> some View {
        HStack {
            Button("Play All", systemImage: "play.fill") { session.performCollectionAction(.play) }
                .buttonStyle(.borderedProminent).disabled(!canQueueCollection)
                .help("Load every page and play the entire collection in order")
            if !compact {
                Button("Shuffle All", systemImage: "shuffle") { session.performCollectionAction(.shuffle) }
                    .disabled(!canQueueCollection)
            }
            Menu {
                if compact {
                    Button("Shuffle All", systemImage: "shuffle") { session.performCollectionAction(.shuffle) }
                        .disabled(!canQueueCollection)
                }
                Button("Play All Next", systemImage: "text.insert") { session.performCollectionAction(.playNext) }
                    .disabled(!canQueueCollection)
                Button("Add All to Queue", systemImage: "text.badge.plus") { session.performCollectionAction(.append) }
                    .disabled(!canQueueCollection)
                if case let .collection(collection) = session.destination {
                    if !collection.isUploaded && collection.kind != .podcast && collection.radioPlaylistID != nil {
                        Button("Start Radio", systemImage: "dot.radiowaves.left.and.right") { session.startRadio(from: collection) }
                    }
                    MusicLinkActions(collection: collection)
                }
                playlistActions
                CollectionLibraryActions(session: session, page: page)
            } label: {
                Label("Collection Actions", systemImage: "ellipsis.circle")
            }
            .labelStyle(.iconOnly).help("Collection Actions")
        }
    }

    @ViewBuilder private var playlistActions: some View {
        if session.account.isSignedIn,
           case let .collection(playlist) = session.destination, playlist.kind == .playlist,
           hasPlaylistMenuActions {
            Menu {
                if session.remoteLibraryEditingEnabled && page.playlistCapabilities.canRename {
                    Button("Rename Playlist…") { presentEditor(.renamePlaylist(playlist)) }
                }
                if session.remoteLibraryEditingEnabled && page.playlistCapabilities.canDelete {
                    Button("Delete Playlist…", role: .destructive) { presentEditor(.deletePlaylist(playlist)) }
                }
                if session.libraryEditCapabilities.playlistDescription && page.playlistCapabilities.canEditDescription,
                   let description = page.playlistDetails?.description {
                    Button("Edit Description…") { presentEditor(.editDescription(playlist, description: description)) }
                }
                if session.libraryEditCapabilities.playlistPrivacy && page.playlistCapabilities.canEditPrivacy,
                   let privacy = page.playlistDetails?.privacy {
                    Button("Edit Visibility…") { presentEditor(.editPrivacy(playlist, privacy: privacy)) }
                }
            } label: {
                Label("Playlist Actions", systemImage: "ellipsis.circle")
            }
            .labelStyle(.iconOnly).menuStyle(.borderlessButton).fixedSize()
            .disabled(session.isEditingLibrary).help("Playlist actions")
        }
    }

    private var hasPlaylistMenuActions: Bool {
        (session.remoteLibraryEditingEnabled && (page.playlistCapabilities.canRename || page.playlistCapabilities.canDelete)) ||
        (session.libraryEditCapabilities.playlistDescription && page.playlistCapabilities.canEditDescription && page.playlistDetails?.description != nil) ||
        (session.libraryEditCapabilities.playlistPrivacy && page.playlistCapabilities.canEditPrivacy && page.playlistDetails?.privacy != nil)
    }

    @ViewBuilder private func reorderActions(for ids: Set<Int>) -> some View {
        if session.account.isSignedIn, session.libraryEditCapabilities.playlistReorder, page.playlistCapabilities.canReorder,
           case let .collection(playlist) = session.destination, playlist.kind == .playlist,
           ids.count == 1, let index = ids.first, page.playlistItems.count == allTracks.count {
            let filtered = session.collectionDisplayOrder != .serviceOrder ||
                !session.collectionFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if let action = PlaylistReorder.action(playlistID: playlist.id, index: index, direction: .up,
                                                   items: page.playlistItems, hasMore: page.continuation != nil, isFiltered: filtered) {
                Button("Move Up in Playlist") { session.submitLibraryEdit(action) }.disabled(session.isEditingLibrary)
            }
            if let action = PlaylistReorder.action(playlistID: playlist.id, index: index, direction: .down,
                                                   items: page.playlistItems, hasMore: page.continuation != nil, isFiltered: filtered) {
                Button("Move Down in Playlist") { session.submitLibraryEdit(action) }.disabled(session.isEditingLibrary)
            }
        }
    }

    @ViewBuilder private func removalAction(for ids: Set<Int>) -> some View {
        if session.remoteLibraryEditingEnabled, page.playlistCapabilities.canRemoveItems,
           case let .collection(playlist) = session.destination, playlist.kind == .playlist {
            let selected = rows.filter { ids.contains($0.id) }
            let references = selected.compactMap(\.removalReference)
            if !selected.isEmpty && references.count == selected.count {
                Button("Remove from Playlist…", role: .destructive) {
                    presentEditor(.removeItems(playlist: playlist, tracks: selected.map(\.track), references: references))
                }.disabled(session.isEditingLibrary)
            }
        }
    }

    private var collectionHeading: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(session.destination.title)
                .font(isPlaylist && layout == .sleeve ? .system(size: 39, weight: .medium, design: .serif) : .largeTitle.bold())
                .lineLimit(3)
                .accessibilityAddTraits(.isHeader).help(session.destination.title)
            if let subtitle = collectionSubtitle {
                Text(verbatim: subtitle).foregroundStyle(.secondary).lineLimit(2)
            }
            if isPlaylist, let collaboration = page.collectionHeader?.collaboration {
                let candidate = PlaylistContributorsPresentation(profile: session.playbackProfileGeneration,
                    account: session.accountGeneration, destination: session.destination, collaboration: collaboration)
                Button("Contributors…", systemImage: "person.2.fill") {
                    guard candidate.isCurrent(in: session) else { return }
                    presentedContributors = candidate
                }
                    .buttonStyle(.borderless)
                    .popover(isPresented: Binding(get: { presentedContributors != nil }, set: {
                        if !$0 { presentedContributors = nil }
                    })) {
                        if let presentation = presentedContributors {
                            PlaylistContributorsView(collaboration: presentation.collaboration,
                                isCurrent: {
                                    presentedContributors?.id == presentation.id && presentation.isCurrent(in: session)
                                })
                                .id(presentation.id)
                                .onDisappear { presentation.removeIfCurrent(from: &presentedContributors) }
                        }
                    }
            }
            if let summary = page.collectionHeader?.summary {
                LabeledContent("Service summary") { Text(verbatim: summary).lineLimit(3).textSelection(.enabled).help(summary) }
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Text(loadedSummary.countDescription(episodes: isEpisodeCollection)).foregroundStyle(.secondary)
            if let duration = loadedSummary.durationDescription {
                Text(duration).font(.caption).foregroundStyle(.secondary)
                    .help("Known duration of loaded playable items; unavailable rows and unloaded pages are excluded.")
            }
            if let description = page.collectionHeader?.description {
                Button("Description…", systemImage: "text.alignleft") { showsDescription = true }
                    .buttonStyle(.borderless)
                    .popover(isPresented: $showsDescription) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Description").font(.headline)
                            ScrollView {
                                Text(verbatim: description).font(.subheadline).textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }.padding(16).frame(width: 420, height: 280)
                    }
            }
            UnavailableMusicNotice(page: page)
        }
    }

    private var isPlaylist: Bool {
        switch session.destination {
        case let .collection(value): value.kind == .playlist && !value.isUploaded
        case let .browse(reference): reference.kind == .playlist
        default: false
        }
    }

    private var loadedSummary: CollectionLoadedSummary { .init(page: page) }
    private var collectionSubtitle: String? {
        if let subtitle = page.collectionHeader?.subtitle { return subtitle }
        if case let .collection(value) = session.destination { return value.subtitle }
        return nil
    }

    private var isEpisodeCollection: Bool {
        if session.destination == .savedEpisodes { return true }
        if case let .collection(collection) = session.destination, collection.kind == .podcast { return true }
        return false
    }
}

private struct CollectionPlaybackStatus: View {
    let session: AppSession

    var body: some View {
        let operation = session.collectionPlayback
        if operation.isLoading {
            HStack {
                ProgressView().controlSize(.small)
                Text("Loading all songs… \(operation.loadedTrackCount) loaded")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Cancel", action: operation.cancel)
            }
        } else if let message = operation.errorMessage {
            HStack {
                Text(message).font(.callout).foregroundStyle(.secondary)
                if operation.canRetry { Button("Try Again") { operation.retry() } }
                Button("Dismiss", action: operation.cancel)
            }
        }
    }
}

private struct PaginationView: View {
    let session: AppSession
    var body: some View {
        VStack(spacing: 10) {
            if let message = session.pageError {
                InlineMessage(message: message, actionTitle: "Try Again") {
                    if session.page?.continuation != nil { session.loadMore() } else { session.reload() }
                }
            }
            if session.isLoadingMore {
                ProgressView("Loading more…").controlSize(.small)
            } else if session.page?.continuation != nil {
                Button("Load More", action: session.loadMore)
                    .frame(maxWidth: .infinity)
                    .disabled(session.collectionPlayback.isLoading)
            }
        }
    }
}
