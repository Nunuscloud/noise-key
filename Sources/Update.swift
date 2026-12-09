import Foundation

// Once-a-day check for a newer GitHub release. It sends one anonymous GET to the
// GitHub API (no identifiers) and can be disabled with NOISE_KEY_NO_UPDATE_CHECK=1.

let releasesPageURL = URL(string: "https://github.com/Nunuscloud/noise-key/releases/latest")!
let latestReleaseAPI = URL(string: "https://api.github.com/repos/Nunuscloud/noise-key/releases/latest")!

/// Numeric dotted-version compare; a leading "v" and non-numeric suffixes are ignored.
func isNewerVersion(_ candidate: String, than current: String) -> Bool {
    func parts(_ version: String) -> [Int] {
        let trimmed = version.hasPrefix("v") || version.hasPrefix("V") ? String(version.dropFirst()) : version
        return trimmed.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 }
    }
    let a = parts(candidate), b = parts(current)
    for i in 0 ..< max(a.count, b.count) {
        let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
        if x != y { return x > y }
    }
    return false
}

func updateNotice(_ version: String, language: String = Locale.preferredLanguages.first ?? "en") -> String {
    language.hasPrefix("ko")
        ? "Noise Key \(version) 버전이 나왔어요. GitHub Releases에서 받을 수 있어요."
        : "Noise Key \(version) is available on GitHub Releases."
}

private final class TagBox: @unchecked Sendable { var tag: String? }

/// Latest published (non-prerelease) tag, without the leading "v"; nil on any failure.
func fetchLatestReleaseTag(timeout: TimeInterval = 3) -> String? {
    var request = URLRequest(url: latestReleaseAPI, timeoutInterval: timeout)
    request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    request.setValue("noise-key", forHTTPHeaderField: "User-Agent")
    let box = TagBox()
    let done = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: request) { data, response, _ in
        defer { done.signal() }
        guard (response as? HTTPURLResponse)?.statusCode == 200, let data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String else { return }
        box.tag = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }.resume()
    _ = done.wait(timeout: .now() + timeout + 1)
    return box.tag
}

struct UpdateState: Codable, Equatable {
    var lastCheck: Date?
    var latest: String?
    var notified: String?
}

struct UpdateChecker {
    var stateURL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("io.nunu.noisekey/update-check.json")
    var interval: TimeInterval = 24 * 60 * 60
    var now: () -> Date = Date.init
    var fetchLatest: () -> String? = { fetchLatestReleaseTag() }
    var disabled = ProcessInfo.processInfo.environment["NOISE_KEY_NO_UPDATE_CHECK"] == "1"

    func loadState() -> UpdateState {
        guard let data = try? Data(contentsOf: stateURL),
              let state = try? JSONDecoder().decode(UpdateState.self, from: data) else { return UpdateState() }
        return state
    }

    func saveState(_ state: UpdateState) {
        try? FileManager.default.createDirectory(at: stateURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: stateURL, options: .atomic) }
    }

    /// At most once per interval, ask GitHub for the latest release. Returns a newer
    /// version only the first time it is seen, so each release is announced once.
    func newVersionToAnnounce(current: String) -> String? {
        guard !disabled else { return nil }
        var state = loadState()
        if let last = state.lastCheck, now().timeIntervalSince(last) < interval { return nil }
        state.lastCheck = now()
        saveState(state)  // count failed attempts too, so offline runs don't retry every time
        guard let latest = fetchLatest() else { return nil }
        state.latest = latest
        defer { saveState(state) }
        guard isNewerVersion(latest, than: current), state.notified != latest else { return nil }
        state.notified = latest
        return latest
    }

    /// Newer version already known from an earlier check (no network).
    func knownNewerVersion(current: String) -> String? {
        guard !disabled, let latest = loadState().latest, isNewerVersion(latest, than: current) else { return nil }
        return latest
    }
}
