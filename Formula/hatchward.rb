class Hatchward < Formula
  # Rendered by bin/brew-formula and committed to hatchward/homebrew-tap by the
  # `distribute` job in .github/workflows/release.yml. Do not hand-edit the copy
  # in the tap: the next release overwrites it. Edit this template instead.
  desc "Hosted agent-fleet runner"
  homepage "https://hatchward.dev"

  # Stated explicitly, and it has to be. Homebrew otherwise scans a version out
  # of the /download/<tag>/ path segment — but the tap namespaces its tags as
  # `hatchward-v1.2.3`, which does not parse as a version, so the scan falls
  # through to the filename and infers `64` from the trailing arch digits of
  # `hatchward_v1.2.3_darwin_arm64.tar.gz`. Verified: with the prefixed tag and
  # no version line, `brew info` reports `stable 64`.
  #
  # This block previously said the opposite — that stating a version fails
  # `brew audit --strict` as "redundant with version scanned from URL". That is
  # true only while the scan yields the same answer, which the namespaced tag
  # ended. Re-verified against this exact formula: `audit --strict` exits 0.
  #
  # So the two facts are linked. If the tag prefix is ever dropped, the scan
  # starts working again, this line becomes redundant, and audit starts failing
  # — change both together.
  version "0.14.0"

  # The EULA has no SPDX identifier, and :cannot_represent is the documented
  # value for that. A bare string like "Proprietary" is not a valid expression
  # and fails audit.
  license :cannot_represent

  # NOT depends_on "git". Homebrew lists git among the tools macOS provides, so
  # uses_from_macos takes the system one and installs nothing; depends_on would
  # pull the git formula and its dependency tree onto every machine for no gain.
  # On Linux this degrades to a real dependency, which is what we want there.
  uses_from_macos "git"

  # Four bare Mach-O/ELF tarballs, one per target, each containing the binary
  # and LICENSE. No bottle block: bottles are for formulae Homebrew builds, and
  # `bottle :unneeded` was removed from the DSL. A tap formula shipping
  # prebuilt binaries simply has neither.
  #
  # on_linux is NOT optional. Formula#initialize runs validate_attributes!
  # unconditionally, which raises when stable.url is blank — so a macOS-only
  # formula fails to CONSTRUCT on Linux rather than failing to install, and
  # `brew install`, `info`, `search` and `readall` all die with
  # "invalid attribute for formula ... url ()".
  on_macos do
    on_arm do
      url "https://github.com/hatchward/homebrew-tap/releases/download/hatchward-v0.14.0/hatchward_v0.14.0_darwin_arm64.tar.gz"
      sha256 "2fc52d48fb4bf48e7938e7e9eddce27fdcf332ac588cd062282ab664f9ef834d"
    end
    on_intel do
      url "https://github.com/hatchward/homebrew-tap/releases/download/hatchward-v0.14.0/hatchward_v0.14.0_darwin_amd64.tar.gz"
      sha256 "c336d5f6cc6dcb8dc04c3e7ae68f33a18645871a2b8c641c305f89e19dd8bd13"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hatchward/homebrew-tap/releases/download/hatchward-v0.14.0/hatchward_v0.14.0_linux_arm64.tar.gz"
      sha256 "a3385a06c5dabb3359ebd06bfc6cd2b6a9af7b3b3d583d6f0030ca43944d3aef"
    end
    on_intel do
      url "https://github.com/hatchward/homebrew-tap/releases/download/hatchward-v0.14.0/hatchward_v0.14.0_linux_amd64.tar.gz"
      sha256 "7e1fae41ed0647be28a725318d1ccc77eef84cbe8a35e35ef7afdc0e2b549562"
    end
  end

  def install
    bin.install "hatchward"
    # hatchward is licensed, not sold, and the tarball is world-downloadable.
    # The terms travel with it.
    doc.install "LICENSE"
  end

  # `brew services start hatchward` runs the hosted runner, for operators who
  # manage everything else on the box that way. Bare `hatchward` IS the whole
  # operator loop: it joins this machine to a project on first run (given an
  # enrollment code) and runs it on every run after.
  #
  # opt_bin, not bin. bin resolves into the VERSIONED Cellar directory that the
  # next `brew upgrade` deletes; opt_bin is the stable symlink Homebrew
  # repoints, and a service naming the other one dies at the upgrade with its
  # complaint going somewhere nobody looks. `hatchward service install` keeps
  # the same path unresolved for exactly this reason.
  #
  # This and `hatchward service install`'s own launchd agent are TWO
  # supervisors for the same runner. `hatchward service status` reports what
  # is actually installed. Pick one.
  service do
    run [opt_bin/"hatchward"]
    keep_alive true
    log_path var/"log/hatchward-runner.log"
    error_log_path var/"log/hatchward-runner.log"
  end

  # Homebrew re-signs a Mach-O ad-hoc if keg relocation rewrites it. That never
  # fires here — a CGO_ENABLED=0 Go binary carries no Cellar paths to rewrite —
  # but if a Developer ID signature is ever added upstream, check that this
  # still holds before trusting the installed binary to be notarized.

  test do
    assert_match "v0.14.0", shell_output("#{bin}/hatchward --version")
  end
end
