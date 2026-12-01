import MusicCore
import SwiftUI
import YouTubeMusic

enum PlaylistLayout: String {
    case sleeve, tracks
    static let preferenceKey = "playlistLayout"
}

struct SleeveAlbum: Identifiable {
    enum ID: Hashable {
        case service(String)
        case label(String, String)
    }
    let id: ID
    let title: String
    let representative: Track

    static func albums(in tracks: [Track]) -> [Self] {
        var seen: Set<ID> = []
        return tracks.compactMap { track in
            let reference = track.isServiceTrack ? track.albumReference : nil
            guard let name = reference?.title ?? track.album, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            let id = reference.map { ID.service($0.id) } ?? .label(name, track.artist)
            guard seen.insert(id).inserted else { return nil }
            return Self(id: id, title: name, representative: track)
        }
    }
}

struct SleeveHeader<Content: View>: View {
    let artworkURL: URL?
    var videoID: String? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 24) {
                content().frame(minWidth: 230, maxWidth: .infinity, alignment: .leading)
                if artworkURL != nil || videoID != nil { ArtworkView(url: artworkURL, size: 194, videoID: videoID) }
            }
            HStack(spacing: 12) {
                content().frame(maxWidth: .infinity, alignment: .leading)
                if artworkURL != nil || videoID != nil { ArtworkView(url: artworkURL, size: 74, videoID: videoID) }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { MusicSurface(.feature) }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct PlaylistAlbumShelf: View {
    let tracks: [Track]
    let session: AppSession
    let showMatches: (String) -> Void

    var body: some View {
        let albums = SleeveAlbum.albums(in: tracks)
        if albums.isEmpty {
            ContentUnavailableView("No album information", systemImage: "square.stack",
                description: Text("Open Track Index to see the songs in this playlist."))
        } else {
            VStack(alignment: .leading, spacing: 14) {
                Text("Albums in this playlist").font(.system(.title, design: .serif).weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 134, maximum: 175), spacing: 16)],
                          alignment: .leading, spacing: 20) {
                    ForEach(albums) { album in
                        Button {
                            switch album.id {
                            case .service(let id):
                                session.navigate(to: .collection(MusicCollection(id: id, kind: .album, title: album.title,
                                    artworkURL: album.representative.remoteArtworkURL)))
                            case .label:
                                showMatches(album.title)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Color.clear.aspectRatio(1, contentMode: .fit).overlay {
                                    GeometryReader { box in
                                        ArtworkView(url: album.representative.remoteArtworkURL,
                                            size: box.size.width, videoID: album.representative.remoteArtworkVideoID)
                                    }
                                }
                                Text(album.title).font(.headline).lineLimit(2)
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        .accessibilityHint(album.representative.albumReference == nil ? "Filter loaded songs by album" : "Open album")
                    }
                }
            }
        }
    }
}
