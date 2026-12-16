import Foundation
import Testing
@testable import BarTab

/// Package names, homepages and release links come from outside BarTab. These
/// pin down that none of them can become shell code, a brew flag, or a non-web
/// link — each was possible before the fixes these tests accompany.

@Suite("Run in Terminal script")
struct TerminalScriptTests {
    /// Writes the real generated script into a fresh directory, runs it with
    /// brew swapped for /usr/bin/true, and reports whether a file named MARKER
    /// appeared — i.e. whether anything in `token` executed.
    private func payloadExecutes(_ token: String) throws -> Bool {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("bartab-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let script = OperationCenter.terminalScript(
            brew: URL(fileURLWithPath: "/usr/bin/true"),
            arguments: BrewArguments.forPackage(["install", "--cask"], token)
        )
        let file = dir.appendingPathComponent("run.command")
        try script.write(to: file, atomically: true, encoding: .utf8)

        let bash = Process()
        bash.executableURL = URL(fileURLWithPath: "/bin/bash")
        bash.arguments = [file.path]
        bash.currentDirectoryURL = dir
        bash.standardOutput = FileHandle.nullDevice
        bash.standardError = FileHandle.nullDevice
        try bash.run()
        bash.waitUntilExit()
        return FileManager.default.fileExists(atPath: dir.appendingPathComponent("MARKER").path)
    }

    @Test("$(…) in a package name doesn't execute")
    func commandSubstitution() throws {
        #expect(try payloadExecutes("evil$(touch MARKER)") == false)
    }

    @Test("Backticks in a package name don't execute")
    func backticks() throws {
        #expect(try payloadExecutes("evil`touch MARKER`") == false)
    }

    @Test("A single quote can't break out of the quoting")
    func singleQuoteBreakout() throws {
        #expect(try payloadExecutes("x'; touch MARKER; echo '") == false)
    }

    @Test("Newlines and semicolons stay inside the argument")
    func newlineAndSemicolon() throws {
        #expect(try payloadExecutes("x\ntouch MARKER") == false)
        #expect(try payloadExecutes("x; touch MARKER") == false)
    }

    @Test("The harness itself does detect execution")
    func harnessCanDetect() throws {
        // Guards against the tests above passing because nothing ever runs.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("bartab-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let bash = Process()
        bash.executableURL = URL(fileURLWithPath: "/bin/bash")
        bash.arguments = ["-c", "echo \"$(touch MARKER)\""]
        bash.currentDirectoryURL = dir
        try bash.run(); bash.waitUntilExit()
        #expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("MARKER").path))
    }

    @Test("An empty argument survives quoting")
    func emptyArgument() {
        #expect(OperationCenter.shellQuote("") == "''")
    }
}

@Suite("brew arguments")
struct BrewArgumentsTests {
    @Test("The package name always follows --")
    func endOfOptions() {
        let args = BrewArguments.forPackage(["uninstall", "--cask"], "--zap")
        #expect(args == ["uninstall", "--cask", "--", "--zap"])
        #expect(args.last == "--zap")
    }
}

@Suite("Links")
struct SafeLinkTests {
    @Test("Web pages are allowed", arguments: [
        "https://brew.sh", "http://example.com/page", "HTTPS://Example.com",
    ])
    func webAllowed(_ link: String) {
        #expect(SafeLink.webPage(link) != nil)
    }

    @Test("Everything else is refused", arguments: [
        "file:///System/Applications/Calculator.app",
        "smb://attacker.example/share",
        "x-apple.systempreferences:com.apple.preference.security",
        "javascript:alert(1)",
        "https://", "not a url", "",
    ])
    func othersRefused(_ link: String) {
        #expect(SafeLink.webPage(link) == nil)
    }

    @Test("Only BarTab's own GitHub releases count", arguments: [
        ("https://github.com/m4ttyj/BarTab/releases/tag/v1.4", true),
        ("http://github.com/m4ttyj/BarTab/releases/tag/v1.4", false),
        ("https://github.com/attacker/BarTab/releases/tag/v9", false),
        ("https://github.com/m4ttyj/BarTabEvil/releases/tag/v9", false),
        ("https://github.com.evil.example/m4ttyj/BarTab/releases", false),
        ("file:///m4ttyj/BarTab/", false),
    ])
    func releaseLinks(_ link: String, _ expected: Bool) throws {
        let url = try #require(URL(string: link))
        #expect(SafeLink.isBarTabRelease(url) == expected)
    }
}

@Suite("Version comparison")
struct VersionTests {
    @Test func numericNotLexical() {
        #expect(AppUpdateChecker.isVersion("1.10", newerThan: "1.9"))
        #expect(!AppUpdateChecker.isVersion("1.9", newerThan: "1.10"))
    }

    @Test func prefixAndPadding() {
        #expect(!AppUpdateChecker.isVersion("v1.4", newerThan: "1.4"))
        #expect(AppUpdateChecker.isVersion("1.4.1", newerThan: "1.4"))
        #expect(!AppUpdateChecker.isVersion("1.4", newerThan: "1.4.0"))
    }
}
