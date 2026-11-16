# The Node half of pairing-buddy: the `pair` daemon, chat pane, `pair setup` and `pair doctor`.
# Its Neovim half is the plugin the `ai` category installs (see lua/custom/plugins/pairing-buddy.lua).
#
# opencode-session.patch supplies the per-conversation id pi-ai needs to send OpenCode's
# `x-opencode-session` header, without which opencode-go refuses every request with 400 MissingSessionID.
#
# `src` is the flake's `plugins-pairing-buddy` input, so the daemon and the plugin are the same revision
# by construction. Keep that input pinned to the release tag the daemon is expected to speak.
#
# v0.11.0's package-lock.json is registry-only, so the offline dependency cache can fetch it. A later
# revision that adds the `semantic-grep` npm dependency would pin it over git+ssh (which the sandbox
# cannot fetch); that needs a `postPatch` rewriting the lock to git+https.
{
  lib,
  buildNpmPackage,
  makeWrapper,
  nodejs_22,
  src,
}: buildNpmPackage rec {
  pname = "pairing-buddy";
  version = "0.11.0";
  inherit src;

  nodejs = nodejs_22;
  npmDepsHash = "sha256-0R4R8Qn9W1tuK6Pswm5OdpN3oLx1Yhrfk7JfZ5KUINY=";

  patches = [ ./opencode-session.patch ];

  # No build script: the package is shipped as plain ESM.
  dontNpmBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  # The suite drives a live daemon and live model endpoints.
  doCheck = false;

  # bin/pair.mjs runs under `#!/usr/bin/env -S node ...`, and the plugin runs the same script from the
  # store, so the daemon needs node on its PATH rather than the builder's.
  postInstall = ''
    wrapProgram $out/bin/pair --prefix PATH : ${lib.makeBinPath [ nodejs_22 ]}
  '';

  meta = {
    description = "AI pairing partner for Neovim: daemon, chat pane, setup and checks";
    homepage = "https://github.com/makefunstuff/pairing-buddy";
    license = lib.licenses.mit;
    mainProgram = "pair";
    platforms = lib.platforms.unix;
  };
}
