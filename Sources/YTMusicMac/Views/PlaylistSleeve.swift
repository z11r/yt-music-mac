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
    var multipleArtists = false

    static func albums(in tracks: [Track]) -> [Self] {
        var albums: [Self] = []
        var positions: [ID: Int] = [:]
        for track in tracks {
            let reference = track.isServiceTrack ? track.albumReference : nil
            guard let name = reference?.title ?? track.album,
                  !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            let id = reference.map { ID.service($0.id) } ?? .label(name, track.artist)
            if let index = positions[id] {
                if albums[index].representative.artist != track.artist { albums[index].multipleArtists = true }
            } else {
                positions[id] = albums.count
                albums.append(Self(id: id, title: name, representative: track))
            }
        }
        return albums
    }
}

struct SleeveHeader<Content: View>: View {
    let artworkURL: URL?
    var videoID: String? = nil
    var compact = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                content().padding(compact ? 14 : 24).frame(minWidth: 255, maxWidth: .infinity, alignment: .leading)
                if artworkURL != nil || videoID != nil {
                    Color.clear.frame(minWidth: 205, maxWidth: .infinity, minHeight: compact ? 144 : 225)
                        .overlay {
                            GeometryReader { box in
                                ArtworkView(url: artworkURL, size: box.size.height, width: box.size.width,
                                            decodeSize: 400, videoID: videoID)
                            }
                        }
                }
            }
            HStack(spacing: 12) {
                content().frame(maxWidth: .infinity, alignment: .leading)
                if artworkURL != nil || videoID != nil { ArtworkView(url: artworkURL, size: 74, videoID: videoID) }
            }.padding(16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { MusicSurface(.feature) }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct PlaylistAlbumShelf: View {
    let tracks: [Track]
    let width: CGFloat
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
                let count = min(5, albums.count, max(1, Int((width + 16) / 146)))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 80, maximum: 205), spacing: 16), count: count),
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
                                            size: box.size.width, decodeSize: 175, videoID: album.representative.remoteArtworkVideoID)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(album.title).font(.headline).lineLimit(2)
                                    if album.multipleArtists { Text("Various artists").font(.caption).foregroundStyle(.secondary) }
                                    else { Text(album.representative.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        .accessibilityHint(album.representative.albumReference == nil ? "Filter loaded songs by album" : "Open album")
                    }
                }
            }
        }
    }
}
