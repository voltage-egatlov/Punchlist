import XCTest
@testable import PunchlistCore

final class PunchDocumentTests: XCTestCase {
    let sample = """
    # Punchlist
    <!-- a comment that must survive -->

    ## TT · Talk & Tour
    - [x] TT-1 Accept Apple agreements
    - [ ] TT-2 Make privacy policy public
      note: use a private window to check
    - [ ] TT-3 Upload build | after: TT-1, TT-2
    - [ ] TT-4 Pull ASC status | waiting: Apple API lag

    ## JW · Junoon
    - [ ] JW-1 Fix login
    """

    func testParsesProjectsTasksTagsAndNotes() {
        let doc = PunchDocument(text: sample)
        XCTAssertEqual(doc.projects.map(\.prefix), ["TT", "JW"])
        XCTAssertEqual(doc.projects[0].name, "Talk & Tour")
        XCTAssertEqual(doc.projects[0].tasks.count, 4)
        let upload = doc.task(id: "TT-3")!
        XCTAssertEqual(upload.title, "Upload build")
        XCTAssertEqual(upload.after, ["TT-1", "TT-2"])
        XCTAssertEqual(doc.task(id: "TT-2")!.notes, ["note: use a private window to check"])
        XCTAssertEqual(doc.task(id: "tt-4")!.waiting, "Apple API lag")
    }

    func testStatesFollowSequencingAndBlockers() {
        let doc = PunchDocument(text: sample)
        XCTAssertEqual(doc.state(of: doc.task(id: "TT-1")!), .done)
        XCTAssertEqual(doc.state(of: doc.task(id: "TT-2")!), .ready)
        XCTAssertEqual(doc.state(of: doc.task(id: "TT-3")!), .blocked(reasons: ["after TT-2"]))
        XCTAssertEqual(doc.state(of: doc.task(id: "TT-4")!), .blocked(reasons: ["waiting: Apple API lag"]))
        XCTAssertEqual(doc.nextUp(in: doc.projects[0])?.id, "TT-2")
        XCTAssertEqual(doc.readyCount, 2)
    }

    func testToggleUnblocksDependentsAndKeepsOtherLines() throws {
        var doc = PunchDocument(text: sample)
        try doc.toggle(id: "TT-2")
        XCTAssertEqual(doc.state(of: doc.task(id: "TT-3")!), .ready)
        XCTAssertTrue(doc.text.contains("<!-- a comment that must survive -->"))
        XCTAssertTrue(doc.text.contains("- [x] TT-2 Make privacy policy public"))
        try doc.toggle(id: "TT-2")
        XCTAssertEqual(doc.text, PunchDocument(text: sample).text)
    }

    func testAddWithPrefixPlacesTaskLastInProjectAfterNotes() throws {
        var doc = PunchDocument(text: sample)
        let task = try doc.add("tt: Submit for review | after: TT-3")
        XCTAssertEqual(task.id, "TT-5")
        XCTAssertEqual(task.after, ["TT-3"])
        XCTAssertEqual(doc.projects[0].tasks.last?.id, "TT-5")
        // Still above the JW section.
        let lines = doc.text.components(separatedBy: "\n")
        XCTAssertLessThan(lines.firstIndex(of: "- [ ] TT-5 Submit for review | after: TT-3")!,
                          lines.firstIndex(of: "## JW · Junoon")!)
    }

    func testAddWithoutPrefixUsesDefaultAndUnknownPrefixCreatesProject() throws {
        var doc = PunchDocument(text: sample)
        XCTAssertEqual(try doc.add("Write tests", defaultPrefix: "JW").id, "JW-2")
        let new = try doc.add("PL: Ship the menu bar app")
        XCTAssertEqual(new.id, "PL-1")
        XCTAssertEqual(doc.projects.last?.prefix, "PL")
        XCTAssertThrowsError(try doc.add("TT:   "))
    }

    func testEmptyFileAndTasksWithoutIDs() throws {
        var doc = PunchDocument(text: "- [ ] loose task\n")
        XCTAssertEqual(doc.projects.first?.prefix, PunchDocument.inboxPrefix)
        XCTAssertEqual(doc.allTasks.first?.title, "loose task")
        try doc.toggle(id: doc.allTasks[0].id)
        XCTAssertTrue(doc.allTasks[0].isDone)

        var empty = PunchDocument(text: "")
        XCTAssertEqual(try empty.add("first").id, "INBOX-1")
    }
}
