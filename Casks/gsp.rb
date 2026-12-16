cask "gsp" do
  version "0.23.0"
  sha256 "f1251b43ad24182e241e291c85c3b7e7424ce934431c13fff5291ae4cca47b14"

  url "https://github.com/gitosphere/gsp/releases/download/#{version}/gsp-#{version}-macos-arm64.dmg"
  name "Gitosphere CLI"
  desc "Official command-line interface for Gitosphere"
  homepage "https://github.com/gitosphere/gsp"

  depends_on arch: :arm64
  depends_on macos: :golden_gate

  binary "bin/gsp"
  bash_completion "completions/gsp.bash"
  zsh_completion "completions/_gsp"
  fish_completion "completions/gsp.fish"
  artifact "skills/gsp", target: "#{HOMEBREW_PREFIX}/share/gsp/skills/gsp"
  artifact "docs", target: "#{HOMEBREW_PREFIX}/share/gsp/docs"

  # Homebrew quarantines the download, so the first run of each new version waits for a Gatekeeper prompt.
  # Without a screen (ssh, a Git credential helper, a launchd agent) nobody can answer it and gsp hangs.
  # The payload's only Mach-O files are bin/gsp and the Swift runtime libraries directly in lib.
  # Check that each is signed with the Gitosphere Developer ID, then remove the quarantine attribute from
  # exactly those files. A missing bin/gsp or a failed check fails the install. The sha256 above pins the
  # notarized DMG; the notarization itself is not checked here because Homebrew's sandbox for these steps
  # cannot reach it.
  postflight_steps do
    run "/bin/sh",
        args: [
          "-c",
          'requirement="$2"; set -- "$1/bin/gsp" "$1"/lib/*.dylib; ' \
          'for f in "$@"; do case "$f" in *"/lib/*.dylib") continue ;; esac; ' \
          '/usr/bin/codesign --verify --strict -R="$requirement" "$f" || exit 1; done; ' \
          'for f in "$@"; do case "$f" in *"/lib/*.dylib") continue ;; esac; ' \
          'if /usr/bin/xattr -p com.apple.quarantine "$f" >/dev/null 2>&1; then ' \
          '/usr/bin/xattr -d com.apple.quarantine "$f" || exit 1; fi; done',
          "gsp-verify",
          "{{staged_path}}",
          "anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and " \
          "certificate leaf[field.1.2.840.113635.100.6.1.13] exists and " \
          'certificate leaf[subject.OU] = "SPTF653B4J"',
        ]
  end
end
