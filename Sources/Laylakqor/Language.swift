import Foundation

/// The languages the app speaks. macOS itself has no Uzbek, so besides following the system a language can be chosen
/// in the menu.
enum Language: String, CaseIterable {
    case uz, ru, en

    var name: String {
        switch self {
        case .uz: "Oʻzbekcha"
        case .ru: "Русский"
        case .en: "English"
        }
    }

    /// The chosen language, else the first the system prefers that the app speaks, else English.
    static func resolve(choice: String?, preferred: [String]) -> Language {
        if let choice, let language = Language(rawValue: choice) { return language }
        for identifier in preferred {
            if let code = identifier.split(whereSeparator: { "-_".contains($0) }).first, let language = Language(rawValue: String(code)) {
                return language
            }
        }
        return .en
    }

    static var current: Language { resolve(choice: Preferences.language, preferred: Locale.preferredLanguages) }

    /// Where the translations are: the app itself, except in tests.
    static var bundle = Bundle.main
    private static var loaded: [Language: [String: String]] = [:]

    fileprivate var texts: [String: String] {
        if let texts = Self.loaded[self] { return texts }
        let file = Self.bundle.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: rawValue)
        let texts = file.flatMap { NSDictionary(contentsOf: $0) as? [String: String] } ?? [:]
        Self.loaded[self] = texts
        return texts
    }
}

/// The text for `key` in the app's current language, with `values` filled in.
func tr(_ key: String, _ values: CVarArg...) -> String {
    let text = Language.current.texts[key] ?? Language.en.texts[key] ?? key
    return values.isEmpty ? text : String(format: text, arguments: values)
}
