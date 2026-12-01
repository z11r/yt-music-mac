import SwiftUI

/// Shares the existing playback owner and display clock with the main window.
struct ExpandedPlayerView: View {
    let session: AppSession
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width >= 760
            let side: CGFloat = wide ? (geometry.size.width >= 1000 ? 430 : 320) : 228
            VStack(spacing: 0) {
                ScrollView {
                    Group {
                        if wide {
                            HStack(alignment: .center, spacing: 38) {
                                PlaybackCoverView(session: session, size: side)
                                listeningControls
                            }
                        } else {
                            VStack(spacing: 22) {
                                PlaybackCoverView(session: session, size: side)
                                listeningControls
                            }
                        }
                    }
                    .padding(wide ? 32 : 20)
                    .frame(maxWidth: 1140)
                    .frame(maxWidth: .infinity, minHeight: max(0, geometry.size.height - 65))
                }
                Divider()
                HStack(spacing: 14) {
                    Button("Open Main Window", systemImage: "macwindow") { openWindow(id: "main") }
                    Button("Lyrics", systemImage: "text.quote") { openWindow(id: "lyrics") }
                        .disabled(session.currentTrack == nil)
                    Button("Mini-Player", systemImage: "pip") { openWindow(id: "mini-player") }
                    Spacer()
                    VolumeView(session: session).frame(width: wide ? 140 : 100)
                    AudioOutputPicker().frame(width: 22, height: 22)
                }
                .labelStyle(.iconOnly).buttonStyle(.borderless)
                .padding(.horizontal, 22).frame(height: 54)
                .background { MusicSurface(.player) }
            }
        }
        .frame(minWidth: 390, minHeight: 520)
        .background { MusicSurface(.feature) }
    }

    private var listeningControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Listening Room", systemImage: "waveform")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 5) {
                Text(session.currentTrack?.title ?? AppLocalization.text("Choose a Song"))
                    .font(.system(size: 40, weight: .semibold)).lineLimit(3)
                    .textSelection(.enabled).accessibilityAddTraits(.isHeader)
                Text(session.currentTrack?.artist ?? AppLocalization.text("Open your library or search for music."))
                    .font(.title3).foregroundStyle(.secondary).textSelection(.enabled)
                if let track = session.currentTrack {
                    HStack {
                        if let album = track.album { Text(verbatim: album).font(.callout).foregroundStyle(.secondary).lineLimit(1) }
                        ExplicitContentBadge(track: track)
                        TrackMetadataMenu(track: track, session: session)
                        TrackRatingMenu(session: session, track: track)
                        MusicLinkActions(track: track)
                    }
                }
            }
            SeekView(session: session)
            HStack(spacing: 28) {
                ShuffleButton(session: session)
                TransportButtons(session: session)
                RepeatButton(session: session)
            }.frame(maxWidth: .infinity)
            Divider().padding(.vertical, 4)
            HStack {
                Text("Up Next").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("View Queue") { openWindow(id: "queue") }.buttonStyle(.borderless)
            }
            let upcoming = session.queue.upcomingEntries.prefix(3)
            if upcoming.isEmpty {
                Text("No upcoming songs").foregroundStyle(.secondary)
            }
            ForEach(upcoming) { entry in
                Button {
                    session.selectQueueEntry(entry.id)
                } label: {
                    HStack(spacing: 10) {
                        ArtworkView(url: entry.track.remoteArtworkURL, size: 32, videoID: entry.track.remoteArtworkVideoID)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.track.title).font(.headline).lineLimit(1)
                            Text(entry.track.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        if let duration = entry.track.duration {
                            Text(verbatim: playbackTime(duration)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityHint("Play song")
            }
            RadioStatusView(session: session)
            if let message = session.player.errorMessage {
                InlineMessage(message: message, actionTitle: "Retry", action: session.retryPlayback)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CompactPlayerDestinations: View {
    let session: AppSession
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        HStack(spacing: 20) {
            Button("Lyrics", systemImage: "text.quote") { openWindow(id: "lyrics") }
                .disabled(session.currentTrack == nil)
            Button("Queue", systemImage: "list.bullet") { openWindow(id: "queue") }
            Button("Now Playing", systemImage: "music.note") { openWindow(id: "now-playing") }
        }
        .buttonStyle(.borderless)
    }
}
