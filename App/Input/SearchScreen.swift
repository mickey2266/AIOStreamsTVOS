import UIKit

/**
 * The Search page's keyboard in the page itself, as tvOS's own search screens have it: tvOS's search
 * keyboard embedded over the page (not presented over it) for as long as the Search page shows, so
 * the page's results update beneath it as each letter is typed.
 *
 * The linear keyboard runs in one row in the page's space beside the sidebar, as Tubi's does; the sidebar
 * keeps the screen's whole height. The page's content goes below the keys (`layout`, then the bridge's
 * `searchKeys`).
 *
 * The grid keyboard (Settings → General → Keyboard, and always with an IR remote) isn't laid out for
 * here yet: once tvOS draws it, `layout` says `.grid` and the host goes back to the keyboard over the
 * page (`SearchKeyboard`). Which one tvOS draws can't be chosen or asked, only measured.
 *
 * What's typed goes straight into the page's field (`onChange`); a term the page puts there itself
 * comes back with `setText`, without going to the page again.
 */
@MainActor
final class SearchScreen: NSObject, UISearchResultsUpdating, UISearchBarDelegate {
    enum Layout: Equatable {
        /// The keys across the top: where they end, from the screen's top, in points.
        case linear(bottom: CGFloat)
        case grid
    }

    /// What to embed, over the page, at the screen's size.
    let controller: UIViewController
    private let search: UISearchController
    private let container: EmbeddedSearch
    private var text: String
    private let onChange: (String) -> Void

    /// Which keyboard tvOS drew, and where it ends; called as it changes.
    var layout: (Layout) -> Void = { _ in }
    /// The keyboard's Search key, where tvOS gives it one (none is asked for).
    var submitted: () -> Void = {}
    /// The last layout measured, for the next screen to start from.
    private(set) var current: Layout?

    private var focusWatch: NSObjectProtocol?
    private var measureQueued = false

    init(text: String, prompt: String, look: KeyboardLook, onChange: @escaping (String) -> Void) {
        self.text = text
        self.onChange = onChange
        /*
         * A results controller only so tvOS lays the screen out as a search screen with results; see-through,
         * as the page's own results show beneath. (`showsSearchResultsController` is iOS only: the build
         * fails on it.)
         */
        search = UISearchController(searchResultsController: SeeThrough())
        container = EmbeddedSearch(searchController: search)
        container.look = look
        controller = container
        super.init()
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        let bar = search.searchBar
        bar.delegate = self
        bar.text = text
        // No return key (`.search`), which tvOS's one-row keyboard doesn't have: results update as each letter
        // is typed, so the page needs no Search key.
        let trial = Self.nextTrial()
        bar.placeholder = "Test \(trial + 1): \(Self.trials[trial].name)"
        Self.trials[trial].apply(bar)
        NSLog("[search] keyboard trial %d: %@", trial + 1, Self.trials[trial].name)
        container.view.backgroundColor = .clear
        search.view.backgroundColor = .clear
        container.laidOut = { [weak self] in self?.measureSoon() }
        container.appeared = { [weak self] in
            // tvOS lays the keyboard out a moment after the container appears, and again as it settles.
            for delay in [0.0, 0.1, 0.3, 0.6, 1.0] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.measureSoon() }
            }
        }
        // Focus moving is when tvOS has the keyboard laid out, and when it may have swapped it.
        focusWatch = NotificationCenter.default.addObserver(
            forName: UIFocusSystem.didUpdateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.measureSoon() }
        }
    }

    deinit {
        if let focusWatch { NotificationCenter.default.removeObserver(focusWatch) }
    }

    /*
     * TEMPORARY, to find why tvOS draws its older three-row keyboard (letters, digits and symbols, a space bar)
     * where Prime Video and Tubi get the one-row one, with 123 and SPACE keys, on the same Apple TV. Each Search
     * visit tries the next setup of the search field's text traits, named in the field, so a photo of each says
     * which trait brings the three rows. Taken out once known.
     */
    private struct Trial {
        let name: String
        let apply: (UISearchBar) -> Void
    }

    private static let trials: [Trial] = [
        Trial(name: "nothing set") { _ in },
        Trial(name: "keyboard type default") { $0.keyboardType = .default },
        Trial(name: "autocorrection off") { $0.autocorrectionType = .no },
        Trial(name: "capitals off") { $0.autocapitalizationType = .none },
        Trial(name: "dark keyboard") { $0.keyboardAppearance = .dark },
        Trial(name: "all as before") {
            $0.keyboardType = .default
            $0.autocorrectionType = .no
            $0.autocapitalizationType = .none
        },
    ]

    private static let trialKey = "searchScreen.trial"

    /// The setup for this visit, the one after last visit's.
    private static func nextTrial() -> Int {
        let defaults = UserDefaults.standard
        let index = defaults.integer(forKey: trialKey) % trials.count
        defaults.set(index + 1, forKey: trialKey)
        return index
    }

    /// The page's field changed on its own: onto the keyboard's field, without going back to the page.
    func setText(_ value: String) {
        guard value != text else { return }
        text = value
        search.searchBar.text = value
    }

    /**
     * The page has gone: the keyboard with it. tvOS draws the keyboard in a window of its own, and kept it
     * on screen after its container went while its field was still editing.
     */
    func close() {
        if let focusWatch { NotificationCenter.default.removeObserver(focusWatch) }
        focusWatch = nil
        search.searchBar.resignFirstResponder()
        search.isActive = false
        container.view.endEditing(true)
    }

    // MARK: UISearchResultsUpdating

    func updateSearchResults(for searchController: UISearchController) {
        let now = searchController.searchBar.text ?? ""
        guard now != text else { return }
        text = now
        onChange(now)
    }

    // MARK: UISearchBarDelegate

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        submitted()
    }

    // MARK: Measuring

    private func measureSoon() {
        guard !measureQueued else { return }
        measureQueued = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.measureQueued = false
            self.measure()
        }
    }

    /**
     * Which keyboard tvOS drew, read from its views as `SearchKeyboard`'s host reads it: a view of tvOS's
     * keyboard taller than 320 pt and narrower than 900 pt is the grid, a wide, short one the linear. For
     * the linear, where its row ends: the lowest of its keyboard views and the search field above them,
     * with the hairline tvOS draws under the row, so the page starts clear of it. In the screen's points.
     */
    private func measure() {
        guard let window = container.view.window else { return }
        let screen: UIView = window
        var grid = false
        var linear = false
        var bottom: CGFloat = 0
        func look(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            let name = String(describing: type(of: view))
            let frame = view.convert(view.bounds, to: screen)
            if name.contains("Keyboard") {
                let size = view.bounds.size
                if size.height > 320, size.width > 200, size.width < 900 {
                    grid = true
                } else if size.width > 400, size.height > 40, size.height <= 320, frame.minY < screen.bounds.midY {
                    linear = true
                    bottom = max(bottom, frame.maxY)
                }
            } else if name.contains("SearchBar") || name.contains("SearchField") {
                if frame.width > 400, frame.minY < screen.bounds.midY { bottom = max(bottom, frame.maxY) }
            }
            for subview in view.subviews { look(subview) }
        }
        // The keyboard may be drawn in a window of its own.
        for each in window.windowScene?.windows ?? [window] { look(each) }
        let now: Layout
        if grid {
            now = .grid
        } else if linear, bottom > 0 {
            // Below the hairline under the row.
            now = .linear(bottom: (bottom + Self.belowRow).rounded())
        } else {
            return
        }
        switch now {
        case let .linear(bottom): container.bandHeight = bottom
        case .grid: container.bandHeight = 0
        }
        guard now != current else { return }
        current = now
        layout(now)
    }

    /// Room below the keys' row for tvOS's hairline under it.
    private static let belowRow: CGFloat = 12
}

/**
 * The container: says when it appears and lays out, as tvOS places the keyboard then, and draws the band
 * behind the linear keys in the page's background, so the page's rows don't show through the keys as it
 * scrolls beneath them.
 */
private final class EmbeddedSearch: UISearchContainerViewController {
    var laidOut: () -> Void = {}
    var appeared: () -> Void = {}
    /// The page's background as the screen opened. Set before the view loads.
    var look = KeyboardLook()
    /// How far down the band behind the keys runs; nothing until the keys are measured.
    var bandHeight: CGFloat = 0 {
        didSet { if bandHeight != oldValue { view.setNeedsLayout() } }
    }
    private let band = UIView()
    private var bandWash: UIImageView?

    override func viewDidLoad() {
        super.viewDidLoad()
        band.backgroundColor = look.colour
        band.clipsToBounds = true
        band.isUserInteractionEnabled = false
        // The artwork wash at the screen's size, so the band shows the part of it the page shows there.
        if let wash = look.washView() {
            band.addSubview(wash)
            bandWash = wash
        }
        view.insertSubview(band, at: 0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.sendSubviewToBack(band)
        band.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: bandHeight)
        band.isHidden = bandHeight <= 0
        bandWash?.frame = view.bounds
        DispatchQueue.main.async { [weak self] in self?.laidOut() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        appeared()
    }
}

/// Where tvOS keeps a search's results: nothing of its own, so the page's results beneath show.
private final class SeeThrough: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
    }
}
