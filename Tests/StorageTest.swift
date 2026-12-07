import Foundation
@main struct StorageTest {
    @MainActor static func main() {
        SelfTests.run()
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("shiguang-corruption-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent("workspace.json")
        let original = Data("{broken".utf8)
        try! original.write(to: file)
        let store = AppStore(directory: directory)
        precondition(store.error != nil)
        precondition(!store.save())
        precondition(try! Data(contentsOf: file) == original)
        print("PASS: unreadable workspace is protected from overwrite")
    }
}
