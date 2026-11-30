import Foundation

/// One to-do line, e.g. `- [ ] TT-3 Upload the build | after: TT-1, TT-2 | waiting: Apple API`.
public struct PunchTask: Identifiable, Equatable {
    /// "TT-3". Tasks written without an ID get a stand-in like "TT-L12" (from their line).
    public var id: String
    public var prefix: String
    /// The number after the dash; 0 when the line had no ID.
    public var number: Int
    public var title: String
    public var isDone: Bool
    /// IDs that must be done before this one is ready (sequencing).
    public var after: [String]
    /// A blocker outside the list ("Apple API lag", "waiting on Sam"). Empty means none.
    public var waiting: String?
    /// Indented lines directly under the task.
    public var notes: [String]
    /// Where the task sits in the file, so edits only touch that line.
    public var lineIndex: Int
}

/// A `## TT · Talk & Tour` section and the tasks under it, in file order (file order = sequence).
public struct PunchProject: Identifiable, Equatable {
    public var id: String { prefix }
    public var prefix: String
    public var name: String
    /// -1 for tasks that sit above any project header.
    public var headerLine: Int
    public var tasks: [PunchTask]
}

public enum PunchTaskState: Equatable {
    case done
    case ready
    case blocked(reasons: [String])
}

public enum PunchError: Error, Equatable, LocalizedError {
    case emptyTitle
    case unknownTask(String)

    public var errorDescription: String? {
        switch self {
        case .emptyTitle: return "Type something to add."
        case .unknownTask(let id): return "No task \(id)."
        }
    }
}

/// The whole to-do file. Keeps every original line, so anything the parser doesn't understand
/// (comments, blank lines, free text) survives edits untouched.
public struct PunchDocument: Equatable {
    public private(set) var lines: [String]
    public private(set) var projects: [PunchProject] = []

    public static let inboxPrefix = "INBOX"

    public init(text: String) {
        var lines = text.components(separatedBy: "\n")
        if lines.last == "" { lines.removeLast() }
        self.lines = lines
        reparse()
    }

    public var text: String { lines.joined(separator: "\n") + "\n" }

    public var allTasks: [PunchTask] { projects.flatMap(\.tasks) }

    public func task(id: String) -> PunchTask? {
        allTasks.first { $0.id.caseInsensitiveCompare(id) == .orderedSame }
    }

    // MARK: - Sequencing and blockers

    public func state(of task: PunchTask) -> PunchTaskState {
        if task.isDone { return .done }
        var reasons: [String] = []
        let openDeps = task.after.filter { dep in
            guard let found = self.task(id: dep) else { return false }
            return !found.isDone
        }
        if !openDeps.isEmpty {
            reasons.append("after \(openDeps.joined(separator: ", "))")
        }
        if let waiting = task.waiting, !waiting.isEmpty {
            reasons.append("waiting: \(waiting)")
        }
        return reasons.isEmpty ? .ready : .blocked(reasons: reasons)
    }

    /// The first ready task in a project, in file order.
    public func nextUp(in project: PunchProject) -> PunchTask? {
        project.tasks.first { state(of: $0) == .ready }
    }

    public var readyCount: Int {
        allTasks.filter { state(of: $0) == .ready }.count
    }

    // MARK: - Edits

    public mutating func toggle(id: String) throws {
        guard let task = task(id: id) else { throw PunchError.unknownTask(id) }
        let line = lines[task.lineIndex]
        let replacement = task.isDone ? "[ ]" : "[x]"
        if let range = line.range(of: #"\[( |x|X)\]"#, options: .regularExpression) {
            lines[task.lineIndex] = line.replacingCharacters(in: range, with: replacement)
        }
        reparse()
    }

    /// Adds a task from quick-add text.
    ///
    /// `"TT: Upload build | after: TT-2"` goes into project TT (created if new); without a
    /// `PREFIX:` it goes into `defaultPrefix`, else the first project, else INBOX. The new task
    /// gets the next number in its project and is placed after that project's last task, so it
    /// is last in sequence.
    @discardableResult
    public mutating func add(_ input: String, defaultPrefix: String? = nil) throws -> PunchTask {
        var body = input.trimmingCharacters(in: .whitespacesAndNewlines)
        var prefix = defaultPrefix ?? projects.first?.prefix ?? Self.inboxPrefix

        if let match = body.firstMatch(of: #/^([A-Za-z][A-Za-z0-9]{0,7}):\s*(.*)$/#) {
            prefix = String(match.1).uppercased()
            body = String(match.2)
        }

        let parsed = Self.parseTitleAndTags(body)
        guard !parsed.title.isEmpty else { throw PunchError.emptyTitle }

        if !projects.contains(where: { $0.prefix == prefix }) {
            if let last = lines.last, !last.trimmingCharacters(in: .whitespaces).isEmpty {
                lines.append("")
            }
            lines.append("## \(prefix) · \(prefix)")
            reparse()
        }
        guard let project = projects.first(where: { $0.prefix == prefix }) else {
            throw PunchError.unknownTask(prefix)
        }

        let number = (project.tasks.map(\.number).max() ?? 0) + 1
        var line = "- [ ] \(prefix)-\(number) \(parsed.title)"
        if !parsed.after.isEmpty { line += " | after: \(parsed.after.joined(separator: ", "))" }
        if let waiting = parsed.waiting { line += " | waiting: \(waiting)" }

        let insertAt: Int
        if let lastTask = project.tasks.last {
            insertAt = lastTask.lineIndex + 1 + lastTask.notes.count
        } else if project.headerLine >= 0 {
            insertAt = project.headerLine + 1
        } else {
            insertAt = 0
        }
        lines.insert(line, at: min(insertAt, lines.count))
        reparse()
        return task(id: "\(prefix)-\(number)")!
    }

    // MARK: - Parsing

    struct TitleAndTags {
        var title: String
        var after: [String] = []
        var waiting: String?
    }

    /// Splits `"Title | after: A-1, A-2 | waiting: reason"`.
    static func parseTitleAndTags(_ text: String) -> TitleAndTags {
        let parts = text.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        var result = TitleAndTags(title: parts.first ?? "")
        for part in parts.dropFirst() {
            let lower = part.lowercased()
            if lower.hasPrefix("after:") {
                result.after += part.dropFirst("after:".count)
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces).uppercased() }
                    .filter { !$0.isEmpty }
            } else if lower.hasPrefix("waiting:") {
                let reason = part.dropFirst("waiting:".count).trimmingCharacters(in: .whitespaces)
                result.waiting = reason.isEmpty ? nil : reason
            } else if !part.isEmpty {
                // Not a tag: it was a literal "|" in the title.
                result.title += " | " + part
            }
        }
        return result
    }

    private mutating func reparse() {
        var projects: [PunchProject] = []
        var current: PunchProject?
        var lastTaskIndex: Int?

        func flush() {
            if let current { projects.append(current) }
        }

        for (index, line) in lines.enumerated() {
            if let header = line.firstMatch(of: #/^##\s+([A-Za-z][A-Za-z0-9]{0,7})\b\s*[·:\-—]?\s*(.*)$/#) {
                flush()
                let prefix = String(header.1).uppercased()
                let name = String(header.2).trimmingCharacters(in: .whitespaces)
                current = PunchProject(prefix: prefix, name: name.isEmpty ? prefix : name, headerLine: index, tasks: [])
                lastTaskIndex = nil
                continue
            }

            if let taskMatch = line.firstMatch(of: #/^-\s+\[( |x|X)\]\s+(.*)$/#) {
                if current == nil {
                    current = PunchProject(prefix: Self.inboxPrefix, name: "Inbox", headerLine: -1, tasks: [])
                }
                var rest = String(taskMatch.2)
                var prefix = current!.prefix
                var number = 0
                var id = "\(prefix)-L\(index + 1)"
                if let idMatch = rest.firstMatch(of: #/^([A-Za-z][A-Za-z0-9]*)-(\d+)\s+(.*)$/#) {
                    prefix = String(idMatch.1).uppercased()
                    number = Int(idMatch.2) ?? 0
                    id = "\(prefix)-\(number)"
                    rest = String(idMatch.3)
                }
                let parsed = Self.parseTitleAndTags(rest)
                current!.tasks.append(PunchTask(
                    id: id,
                    prefix: prefix,
                    number: number,
                    title: parsed.title,
                    isDone: taskMatch.1 != " ",
                    after: parsed.after,
                    waiting: parsed.waiting,
                    notes: [],
                    lineIndex: index
                ))
                lastTaskIndex = current!.tasks.count - 1
                continue
            }

            // Indented lines straight after a task are its notes.
            if let taskIdx = lastTaskIndex, line.hasPrefix("  ") || line.hasPrefix("\t") {
                let expected = current!.tasks[taskIdx].lineIndex + current!.tasks[taskIdx].notes.count + 1
                if expected == index {
                    current!.tasks[taskIdx].notes.append(line.trimmingCharacters(in: .whitespaces))
                    continue
                }
            }
            lastTaskIndex = nil
        }
        flush()
        self.projects = projects
    }
}
