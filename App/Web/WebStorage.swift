import Foundation

/**
 * The app's copy of the page's localStorage, by origin, in the user defaults.
 * tvOS may drop a web view's data between launches, and the bridge script
 * puts back what is missing as the page starts. tvOS keeps an app's settings
 * well under a megabyte, so the copy stays small. As the working
 * aiostreams-tvos project keeps it.
 */
final class WebStorage {
    private static let key = "aiostreams.webStorageByOrigin"
    /// The UIWebView build's copy, which nothing reads any more.
    private static let oldKeys = ["aiostreams.webStorage", "aiostreams.clearWebStorage"]
    private static let maxChars = 350_000
    private static let maxValue = 100_000

    private var items: [String: [String: String]] = [:]

    init() {
        for old in Self.oldKeys { UserDefaults.standard.removeObject(forKey: old) }
        let saved = UserDefaults.standard.dictionary(forKey: Self.key) ?? [:]
        for (origin, value) in saved {
            guard let entries = value as? [String: Any] else { continue }
            items[origin] = entries.compactMapValues { $0 as? String }
        }
    }

    /// For the bridge script's `__STORAGE__`.
    var json: String {
        JSON.string(items) ?? "null"
    }

    var keyCount: Int {
        items.values.reduce(0) { $0 + $1.count }
    }

    private var size: Int {
        items.values.reduce(0) { total, entries in
            entries.reduce(total) { $0 + $1.key.count + $1.value.count }
        }
    }

    /// The page's copies of custom CSS items (upstream's lib/css-items), each under its text's hash.
    private static let cssPrefix = "aiostreams-web-css:"

    private static func isCss(_ key: String) -> Bool {
        key.hasPrefix(cssPrefix)
    }

    /**
     * A `tvos-storage` message from the page. A value the copy has no room for leaves the one it had,
     * so a full copy never loses the session or the settings by their being written again. The CSS
     * items' copies, which a few large themes can fill it with, only take the room that's left: the
     * page fetches them again where it can, so any other value pushes them out first.
     */
    func apply(_ message: Message) {
        guard let origin = message.text("origin"), !origin.isEmpty else { return }
        if message.flag("clear") == true {
            items[origin] = [:]
            scheduleSave()
            return
        }
        guard let key = message.text("key") else { return }
        var entries = items[origin] ?? [:]
        guard let value = message.text("value") else {
            entries.removeValue(forKey: key)
            items[origin] = entries
            scheduleSave()
            return
        }
        // A CSS item's copy may run past `maxValue` where there's room for it, as it's the first to go
        // when there isn't: a community theme is often longer, and without its copy it waited on the
        // community site at every launch before it showed.
        guard value.count <= Self.maxValue || Self.isCss(key) else {
            // Too long to keep: any other value keeps the one it had.
            items[origin] = entries
            scheduleSave()
            return
        }
        let old = entries[key].map { key.count + $0.count } ?? 0
        var room = Self.maxChars - (size - old)
        if room < key.count + value.count, !Self.isCss(key) {
            for (other, otherEntries) in items {
                for (cssKey, text) in otherEntries where Self.isCss(cssKey) && room < key.count + value.count {
                    items[other]?.removeValue(forKey: cssKey)
                    room += cssKey.count + text.count
                }
            }
            entries = items[origin] ?? [:]
        }
        if room >= key.count + value.count {
            entries[key] = value
        } else if Self.isCss(key) {
            entries.removeValue(forKey: key)
        }
        items[origin] = entries
        scheduleSave()
    }

    private var pendingSave: DispatchWorkItem?

    /// Once a burst of changes settles.
    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.save() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    func save() {
        pendingSave?.cancel()
        pendingSave = nil
        UserDefaults.standard.set(items, forKey: Self.key)
    }

    func clear() {
        pendingSave?.cancel()
        pendingSave = nil
        items.removeAll()
        UserDefaults.standard.removeObject(forKey: Self.key)
    }
}
