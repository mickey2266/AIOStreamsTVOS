import AIOEngine
import Foundation

/**
 * The torrent and usenet engine (Engine/, `EngineHost`) as the page uses it: its stream messages go in
 * with `send` (MainViewController's `receive`), and the host's answers go to `toPage`. The bridge offers
 * the page torrents and usenet (`BridgeScript`), so it asks the server for those versions and plays them
 * from the loopback address the host gives.
 *
 * tvOS takes a suspended app's sockets away, and the host's loopback listener with them, whose accept
 * loop then fails for good: the player's address stops answering. So the host stops as the app leaves
 * the screen (`leftScreen`), unless the picture-in-picture window keeps the app playing, and the next
 * message starts one again on a new address. Back on the screen, the page is told
 * (`tvos-engine-restarted`, patches/web/0110), and opens again what it was playing, where it was; the
 * player doesn't reload the old address itself (`isGone`, `AetherPlayer.becameActive`).
 */
@MainActor
final class EngineStreams {
    static let shared = EngineStreams()

    /// Where the host's messages go, as JSON.
    var toPage: ((String) -> Void)?

    /// `EngineHost.start` has been called; the host itself starts with the first message that needs it.
    private var isSetUp = false
    /// Where the running host serves streams (`http://127.0.0.1:<port>`), from its latest stream-ready.
    private var servedFrom: String?
    /// Where the host stopped while the app was away served them; nothing answers there now.
    private var stoppedFrom: String?
    /// A host stopped as the app left the screen, which the page hasn't been told of yet.
    private var stoppedWhileAway = false

    /// A page message for the host, which starts with the first that needs it (Engine/src/lib.rs).
    @discardableResult
    func send(_ json: String) -> Bool {
        guard setUp() else { return false }
        return EngineHost.send(json)
    }

    /// The host keeps its state and NZBs in Caches, which tvOS may empty when short of space; the
    /// page asks for no disk cache on a TV.
    private func setUp() -> Bool {
        if isSetUp { return true }
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("engine", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        EngineHost.log { line in NSLog("[engine] %@", line) }
        do {
            try EngineHost.start(directory: folder, profile: .tv) { json in
                Task { @MainActor in EngineStreams.shared.received(json) }
            }
        } catch {
            NSLog("[engine] %@", "\(error)")
            return false
        }
        isSetUp = true
        return true
    }

    private func received(_ json: String) {
        if json.contains("\"stream-ready\""), let origin = Self.origin(ofReady: json) {
            // A host serving again: whatever was gone before is behind it.
            servedFrom = origin
            stoppedFrom = nil
        }
        toPage?(json)
    }

    /// The app left the screen. The picture-in-picture window keeps it running and playing, so the
    /// host goes on there.
    func leftScreen(playingInWindow: Bool) {
        guard isSetUp, !playingInWindow, EngineHost.stop() else { return }
        NSLog("[engine] %@", "stopped as the app left the screen")
        stoppedWhileAway = true
        stoppedFrom = servedFrom ?? stoppedFrom
        servedFrom = nil
    }

    /// Back on the screen: whether a host was stopped while the app was away, once.
    func takeStoppedWhileAway() -> Bool {
        defer { stoppedWhileAway = false }
        return stoppedWhileAway
    }

    /// Whether `url` was served by a host since stopped, so nothing answers at it.
    func isGone(_ url: String) -> Bool {
        guard let stoppedFrom else { return false }
        return url.hasPrefix(stoppedFrom + "/")
    }

    /// `http://127.0.0.1:<port>` of a stream-ready message's address.
    private static func origin(ofReady json: String) -> String? {
        guard let data = json.data(using: .utf8),
              let message = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              message["type"] as? String == "stream-ready",
              let url = (message["url"] as? String).flatMap(URLComponents.init(string:)),
              let scheme = url.scheme, let host = url.host, let port = url.port
        else { return nil }
        return "\(scheme)://\(host):\(port)"
    }
}
