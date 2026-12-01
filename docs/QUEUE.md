# Queue behavior

The queue preserves separate occurrences of repeated songs. Filtering searches
loaded song, artist, and album text without changing playback order. Remaining
duration excludes completed entries and labels unknown durations explicitly.

Adjacent entries are grouped by how they entered the queue: Added by You,
Radio, or Autoplay. Groups retain playback order, including when a manual
insertion separates recommended entries. Older saved entries whose source was
not recorded appear under Queue. Source metadata survives move, undo, shuffle,
and named-queue restore. It does not change recording or occurrence identity.

Drag reorder operates within a displayed source group. Move Up and Move Down
can move a selection across groups. Clear the filter to use these controls.
To play selected upcoming songs next, choose Move to Play Next in Queue Actions
or the selection’s context menu. This works while filtering and keeps the
selected entries in queue order. Undo Queue Edit restores the previous order.
Queue changes do not reorder a service playlist.

Choose Clear Upcoming in Queue Actions to remove every entry after the current
song. Earlier entries stay available, and the current song keeps its playback
position. If no entry is current, all queued entries are upcoming. Clear the
filter first so you can see what will be removed. Undo Queue Edit restores the
entries in one step. Repeat, radio and autoplay keep their existing settings.

Saved Queues stores named snapshots for the confirmed account on this Mac.
Opening a saved queue replaces the current queue without autoplay. Metadata
import/export includes song information and canonical service links; it does
not include credentials, account identity, audio, or playback positions.

Drag a song card or selected collection rows into a queue window or inspector
to append them without starting playback. One drag accepts up to 128 songs and
256 KiB of metadata. Selection order and repeated songs are preserved, with new
queue occurrences. A drag from a previous account generation is rejected as a
whole. The internal format contains no artwork URLs, account identity,
credentials, or audio. Native queue reorder remains separate from this copy action.
