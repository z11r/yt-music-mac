import Foundation

enum ServiceLocalization {
    static let bundle: Bundle = {
        if let url = Bundle.main.url(forResource: "YTMusicMac_YouTubeMusic", withExtension: "bundle"),
           let bundle = Bundle(url: url) { return bundle }
        #if YTM_PACKAGED_APP
        return Bundle.main
        #else
        return Bundle.module
        #endif
    }()

    static func text(_ key: StaticString) -> String {
        bundle.localizedString(forKey: String(describing: key), value: nil, table: "Localizable")
    }

    static func format(_ key: StaticString, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale.autoupdatingCurrent, arguments: arguments)
    }
}
