import Foundation
import PunchlistCore

/// Owns the to-do file on disk: loads it, saves edits, and reloads when anything else (you in an
/// editor, Claude in a terminal) changes it.
@MainActor
final class PunchStore: ObservableObject {
    nonisolated static let defaultURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Punchlist/tasks.md")

    @Published private(set) var document = PunchDocument(text: "")
    @Published var errorMessage: String?
    /// Where quick-add puts a task that has no `PREFIX:`. Remembered between launches.
    @Published var defaultPrefix: String? {
        didSet { UserDefaults.standard.set(defaultPrefix, forKey: "defaultPrefix") }
    }
    /// Bumped to ask the view to focus the add field (e.g. after the global shortcut).
    @Published var focusRequest = 0

    let url: URL
    private var lastModified: Date?
    private var timer: Timer?

    init(url: URL = PunchStore.defaultURL) {
        self.url = url
        self.defaultPrefix = UserDefaults.standard.string(forKey: "defaultPrefix")
        createIfMissing()
        reload()
        // Polling the modification date is simple and survives editors that save by replacing
        // the file, which a file-descriptor watcher would lose track of.
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.reloadIfChanged() }
        }
    }

    func toggle(_ task: PunchTask) {
        edit { try $0.toggle(id: task.id) }
    }

    /// Returns true when the task was added, so the view can clear the field.
    func add(_ input: String) -> Bool {
        let prefix = defaultPrefix.flatMap { p in document.projects.contains { $0.prefix == p } ? p : nil }
        return edit { try $0.add(input, defaultPrefix: prefix) }
    }

    @discardableResult
    private func edit(_ change: (inout PunchDocument) throws -> Void) -> Bool {
        // Pick up any outside edit first so we never overwrite it.
        reloadIfChanged()
        var doc = document
        do {
            try change(&doc)
            try doc.text.write(to: url, atomically: true, encoding: .utf8)
            document = doc
            lastModified = modificationDate()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func reloadIfChanged() {
        if modificationDate() != lastModified { reload() }
    }

    private func reload() {
        lastModified = modificationDate()
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            errorMessage = "Can't read \(url.path)"
            return
        }
        let doc = PunchDocument(text: text)
        if doc != document { document = doc }
    }

    private func modificationDate() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    private func createIfMissing() {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let template = """
        # Punchlist
        <!--
        One file, plain text. Edit it anywhere; the menu bar app reloads on save.
          ## TT · Talk & Tour            starts a project (TT is its prefix)
          - [ ] TT-1 Do the thing        a task; "- [x]" when done. Order in the file = sequence.
          - [ ] TT-2 Next | after: TT-1  blocked until TT-1 is done
          - [ ] TT-3 Ship | waiting: Apple   blocked by something outside the list
              indented lines under a task are notes
        Quick add in the app: "TT: Do the thing | after: TT-1" (no prefix = the selected project).
        -->

        """
        try? template.write(to: url, atomically: true, encoding: .utf8)
    }
}
