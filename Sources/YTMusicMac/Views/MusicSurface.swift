import MusicCore
import SwiftUI

/// Read only from the already decoded, cropped cover of the playing song.
enum ArtworkColors {
    static let preferenceKey = "usesPlaybackArtworkColors"

    static func sample(_ image: CGImage) -> CustomAccentRGB? {
        let side = 12
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: side, height: side, bitsPerComponent: 8,
                bytesPerRow: side * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                    CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        // Choose a populated color family without averaging complementary hues into gray.
        var bins = Array(repeating: (count: 0, r: 0, g: 0, b: 0), count: 64)
        for i in stride(from: 0, to: pixels.count, by: 4) where pixels[i + 3] >= 240 {
            let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
            guard max(r, g, b) - min(r, g, b) >= 26 else { continue }
            let key = (r / 64) * 16 + (g / 64) * 4 + b / 64
            bins[key].count += 1
            bins[key].r += r
            bins[key].g += g
            bins[key].b += b
        }
        guard let bin = bins.max(by: { $0.count < $1.count }), bin.count >= 3 else { return nil }
        let scale = Double(bin.count * 255)
        return CustomAccentRGB(red: Double(bin.r) / scale, green: Double(bin.g) / scale,
                               blue: Double(bin.b) / scale, opacity: 1)
    }
}

struct PlaybackCoverColor: Equatable {
    let url: URL?
    let videoID: String?
    let color: CustomAccentRGB

    func matches(_ track: Track?) -> Bool {
        track != nil && url == track?.remoteArtworkURL && videoID == track?.remoteArtworkVideoID
    }
}

extension EnvironmentValues {
    @Entry var playbackCoverColor: CustomAccentRGB? = nil
    @Entry var usesPlaybackArtworkColors = true
}

struct MusicSurface: View {
    enum Role { case canvas, panel, feature, player }
    let role: Role
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.playbackCoverColor) private var cover

    init(_ role: Role) { self.role = role }

    var body: Color {
        if contrast == .increased || reduceTransparency {
            return Color(nsColor: role == .canvas ? .textBackgroundColor : .windowBackgroundColor)
        } else {
            let dark = scheme == .dark
            let base: (r: Double, g: Double, b: Double)
            let amount: Double
            switch role {
            case .canvas: base = dark ? (24, 25, 28) : (250, 249, 246); amount = dark ? 0.08 : 0.03
            case .panel: base = dark ? (32, 33, 37) : (240, 239, 235); amount = dark ? 0.12 : 0.055
            case .feature: base = dark ? (39, 41, 46) : (237, 234, 226); amount = dark ? 0.23 : 0.15
            case .player: base = dark ? (28, 30, 35) : (246, 245, 241); amount = dark ? 0.16 : 0.08
            }
            return Color(.sRGB, red: channel(base.r, cover?.red, amount), green: channel(base.g, cover?.green, amount),
                  blue: channel(base.b, cover?.blue, amount))
        }
    }

    private func channel(_ base: Double, _ sample: UInt8?, _ amount: Double) -> Double {
        guard let sample, let cover else { return base / 255 }
        // Dark pigments need a little lift to keep their hue visible on both surfaces.
        let low = Double(min(cover.red, cover.green, cover.blue))
        let spread = Double(max(cover.red, cover.green, cover.blue)) - low
        let pigment = 32 + 190 * (Double(sample) - low) / max(80, spread)
        return (base + (pigment - base) * amount) / 255
    }
}

struct PlaybackCoverView: View {
    let session: AppSession
    let size: CGFloat
    @Environment(\.usesPlaybackArtworkColors) private var usesColor

    var body: some View {
        let track = session.currentTrack
        ArtworkView(url: track?.remoteArtworkURL, size: size, videoID: track?.remoteArtworkVideoID,
                    reportColor: usesColor ? { value in
            guard session.acceptsProfileActions, value.matches(session.currentTrack),
                  session.playbackCoverColor?.matches(session.currentTrack) != true else { return }
            session.playbackCoverColor = value
        } : nil)
    }
}
