# Updated by .github/workflows/publish.yml on each release.
class Tyssh < Formula
  desc "Cluster SSH for macOS Terminal.app"
  homepage "https://github.com/tomkins/TyphonSSH"
  url "https://github.com/tomkins/TyphonSSH/releases/download/0.5/tyssh-0.5-macos-universal.tar.gz"
  sha256 "8fd0e42d86a5aad29802e41cbb2f4cdad3b3204371b154dcf7898ba7459a5a7a"
  license "BSD-3-Clause"

  depends_on macos: :sequoia

  def install
    bin.install "tyssh"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tyssh --version")
  end
end
