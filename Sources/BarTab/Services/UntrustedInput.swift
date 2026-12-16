import Foundation

// Package names, homepages and release links all arrive from outside BarTab:
// Homebrew's JSON (which includes any third-party tap you've added), the
// formulae.brew.sh API, and GitHub. These are the rules for letting them near a
// command line or `NSWorkspace.open`.

/// Arguments for a brew command that acts on one package.
enum BrewArguments {
    /// Puts `--` before the package name, which ends brew's option parsing.
    ///
    /// Without it a name is read as a flag if it starts with a dash: in testing,
    /// `brew info --formula --verbose` printed install-wide statistics instead of
    /// looking anything up. A name like `--zap` or `--force` would change what an
    /// uninstall does. Every brew command BarTab uses honours `--`.
    static func forPackage(_ options: [String], _ token: String) -> [String] {
        options + ["--", token]
    }
}

/// Links that are safe to hand to `NSWorkspace.open`.
enum SafeLink {
    /// A web page, or nil.
    ///
    /// `NSWorkspace.open` acts on any scheme: `file://` launches a local app,
    /// `smb://` mounts a remote share, and other apps register schemes of their
    /// own. Homepages come from package metadata, so only http and https get
    /// through — which is every real homepage: all 16,720 in the catalogue.
    static func webPage(_ string: String?) -> URL? {
        guard let string, let url = URL(string: string),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty
        else { return nil }
        return url
    }

    /// True only for a page in BarTab's own GitHub repository. The release link
    /// comes from GitHub's API and is persisted in preferences, so it's checked
    /// both when it arrives and before it's opened.
    static func isBarTabRelease(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https"
            && url.host?.lowercased() == "github.com"
            && url.path.hasPrefix("/m4ttyj/BarTab/")
    }
}
