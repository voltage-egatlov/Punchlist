import AppKit
import PunchlistCore
import ServiceManagement
import SwiftUI

struct ContentView: View {
    @ObservedObject var store: PunchStore
    @State private var input = ""
    @State private var showDone = false
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @FocusState private var addFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            addBar
            Divider()
            if store.document.projects.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(store.document.projects) { project in
                            projectSection(project)
                        }
                    }
                    .padding(12)
                }
            }
            Divider()
            footer
        }
        .frame(width: 380, height: 520)
        .onChange(of: store.focusRequest) { addFocused = true }
        .onAppear { addFocused = true }
    }

    // MARK: - Add

    private var addBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Add a to-do…", text: $input)
                .textFieldStyle(.roundedBorder)
                .focused($addFocused)
                .onSubmit {
                    if store.add(input) { input = "" }
                }
            HStack(spacing: 6) {
                Text("Goes to")
                    .foregroundStyle(.secondary)
                Menu(targetLabel) {
                    ForEach(store.document.projects) { project in
                        Button("\(project.prefix) · \(project.name)") { store.defaultPrefix = project.prefix }
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                Spacer()
                Text("PREFIX: … | after: ID | waiting: …")
                    .foregroundStyle(.tertiary)
            }
            .font(.caption)
            if let error = store.errorMessage {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(12)
    }

    private var targetLabel: String {
        let projects = store.document.projects
        let prefix = store.defaultPrefix.flatMap { p in projects.contains { $0.prefix == p } ? p : nil }
            ?? projects.first?.prefix
            ?? PunchDocument.inboxPrefix
        return prefix
    }

    // MARK: - List

    private func projectSection(_ project: PunchProject) -> some View {
        let open = project.tasks.filter { !$0.isDone }
        let done = project.tasks.filter(\.isDone)
        let next = store.document.nextUp(in: project)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(project.prefix).font(.caption.bold().monospaced())
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 4))
                Text(project.name).font(.headline)
                Spacer()
                Text("\(open.count) open").font(.caption).foregroundStyle(.secondary)
            }
            if open.isEmpty {
                Text("All done").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(open) { task in
                row(task, isNext: task.id == next?.id)
            }
            if showDone {
                ForEach(done) { task in row(task, isNext: false) }
            }
        }
    }

    private func row(_ task: PunchTask, isNext: Bool) -> some View {
        let state = store.document.state(of: task)
        let blockedReasons: [String] = {
            if case .blocked(let reasons) = state { return reasons }
            return []
        }()

        return HStack(alignment: .top, spacing: 8) {
            Button { store.toggle(task) } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isDone ? Color.green : Color.secondary)
                    .font(.system(size: 15))
            }
            .buttonStyle(.plain)
            .help(task.isDone ? "Mark not done" : "Mark done")

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(task.id).font(.caption.monospaced()).foregroundStyle(.secondary)
                    Text(task.title)
                        .strikethrough(task.isDone)
                        .foregroundStyle(task.isDone ? .secondary : .primary)
                        .fixedSize(horizontal: false, vertical: true)
                    if isNext {
                        Text("NEXT").font(.caption2.bold())
                            .padding(.horizontal, 4).padding(.vertical, 1)
                            .background(Color.accentColor.opacity(0.2), in: RoundedRectangle(cornerRadius: 3))
                            .foregroundStyle(Color.accentColor)
                    }
                }
                ForEach(blockedReasons, id: \.self) { reason in
                    Label(reason, systemImage: reason.hasPrefix("after") ? "arrow.turn.down.right" : "hourglass")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                ForEach(task.notes, id: \.self) { note in
                    Text(note).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .opacity(blockedReasons.isEmpty ? 1 : 0.6)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Spacer()
            Text("Nothing here yet").font(.headline)
            Text("Try \"TT: Upload the build\"").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 12) {
            Toggle("Show done", isOn: $showDone)
            Toggle("Open at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        store.errorMessage = "Open at login: \(error.localizedDescription)"
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
            Spacer()
            Button("File") { NSWorkspace.shared.open(store.url) }
                .help(store.url.path)
            Button("Quit") { NSApp.terminate(nil) }
        }
        .toggleStyle(.checkbox)
        .font(.caption)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
