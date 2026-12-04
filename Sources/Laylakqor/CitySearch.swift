import AppKit

/// Asks for a city by name and lets one of those found be chosen.
enum CitySearch {
    static func run(then chosen: @escaping (Place) -> Void) {
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        guard ask(tr("weather.search"), accept: tr("weather.find"), with: field) else { return }
        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        WeatherStation.find(name, in: .current) { places in
            guard let places else { return tell(tr("weather.offline")) }
            guard !places.isEmpty else { return tell(tr("weather.notfound")) }
            let list = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
            // Straight into the menu: the button itself drops items of the same title.
            for place in places {
                list.menu?.addItem(NSMenuItem(title: [place.name, place.detail].compactMap { $0 }.joined(separator: ", "), action: nil, keyEquivalent: ""))
            }
            guard ask(tr("weather.search"), accept: tr("weather.choose"), with: list), places.indices.contains(list.indexOfSelectedItem) else { return }
            chosen(places[list.indexOfSelectedItem])
        }
    }

    private static func ask(_ question: String, accept: String, with view: NSView) -> Bool {
        let alert = NSAlert()
        alert.messageText = question
        alert.addButton(withTitle: accept)
        alert.addButton(withTitle: tr("weather.cancel"))
        alert.accessoryView = view
        alert.window.initialFirstResponder = view
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }

    private static func tell(_ text: String) {
        let alert = NSAlert()
        alert.messageText = text
        NSApp.activate()
        alert.runModal()
    }
}
