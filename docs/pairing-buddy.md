# pairing-buddy

An AI pair programmer ([makefunstuff/pairing-buddy](https://github.com/makefunstuff/pairing-buddy)):
a daemon that watches what you do in Neovim and the terminals, says one line under your cursor when it
spots something, runs your tests on save, and edits only when you hand it the wheel.

Two halves, and they come from different places:

| Half | Where it comes from |
| --- | --- |
| the Neovim plugin | the `ai` category: flake inputs `plugins-pairing-buddy` (tag `v0.11.0`) and `plugins-semantic-grep-nvim`, spec in `lua/custom/plugins/pairing-buddy.lua` |
| the daemon and `pair` CLI | `pkgs/pairing-buddy`, built by this flake from the same input, exposed as `packages.<system>.pairing-buddy` |

The plugin talks to the daemon over a unix socket (`$PAIR_SOCKET`, else `$XDG_RUNTIME_DIR/pairing-buddy.sock`).
It does not start it: without a daemon the plugin warns once and waits.

## Personal only

`lua/custom/plugins/pairing-buddy.lua` disables the whole plugin when `IS_WORK` is set
(`utils.init.is_work()`), and `PAIR_DISABLE=1` disables it anywhere. Disabled means lazy never loads
`plugin/pair.lua`: no `:Pair`, no `Alt-` keys, no socket connection.

That matters beyond taste: Pair reads your buffers, your `:terminal` output, your searches and your
jumps, keeps conversations in `~/.local/state/pairing-buddy`, and sends code to the model endpoint.
The models here are personal subscriptions, so it stays off the work machine — the daemon is not
installed there either.

> Two predicates, one meaning: `utils.is_work()` is true on the work machine, and `utils.nowork()` (the
> older name) is `not is_work()`. The plugin gates on `not is_work()`; everything older gates on
> `nowork()`. Both say "away from work" now — before, `nowork()` was `IS_WORK == 'Y'`, so the older
> gates were quietly on at work and off at home.

## Running the daemon yourself, with no service

This setup installs **no** service: nothing starts at login and nothing restarts the daemon for you.
`pair setup` is therefore not run — it is what installs the systemd unit (and it would also install a
Herdr panel). Everything `pair setup` does that we need is one config file and the logins, below.

Three ways to run it:

```sh
pair chat          # the chat pane; starts the daemon in the background first if it is not running
pair daemon        # the daemon in the foreground (Ctrl-C stops it)
pair supervise     # the daemon in the foreground, restarted 2 s after it fails
```

`pair chat` (and `:Pair chat` in Neovim, which runs the plugin's own copy of the script) calls
`ensureDaemon`: with no service installed it spawns `pair supervise` detached, logs to
`~/.local/state/pairing-buddy/daemon.log`, and waits for the socket. So the everyday flow is:
open Neovim, `:Pair chat` (or `pair` beside it in a terminal), work. Nothing is left running after a
clean stop.

To stop it: `pkill -f 'pair[.]mjs supervise'` (a clean SIGTERM stops the supervisor and the daemon).
`pair doctor` says whether it is up:

```
✓ daemon   version 0.11.0, up 0 min, 0 sessions
! service  not installed: `pair setup` makes the daemon start at login and restart when it fails
```

The `! service` line is expected here and harmless.

## One-time setup, without `pair setup`

```sh
# 1. config (see below); the daemon re-reads it on save, so later edits need no restart
$EDITOR ~/.config/pairing-buddy/config.json      # or copy config.example.json from the package

# 2. the subscription keys, stored once in ~/.config/pairing-buddy/auth.json (0600).
#    Piping works, so a key you already have elsewhere can be reused:
node -e 'console.log(require(process.env.HOME+"/.pi/agent/auth.json")["opencode-go"].key)' | pair auth login opencode-go
node -e 'console.log(require(process.env.HOME+"/.pi/agent/auth.json").commandcode.key)'      | pair auth login commandcode

pair auth list      # who is logged in; `pair auth models opencode-go` for the ids
pair doctor         # every line but `service` should pass
```

Both keys can live in `auth.json` at the same time, which is what makes switching cheap.

## Config

`~/.config/pairing-buddy/config.json` (JSON with `//` comments). Deliberately **not** in nix: it holds
model choices that change as plans run out, and the daemon applies a new `model`/`models` entry
between turns — no restart, no rebuild, no home-manager switch.

OpenCode Go for both roles:

```jsonc
{
  "models": {
    // it scores every candidate remark, so keep it near one second
    "watcher": {"provider": "opencode-go", "model": "glm-5.3-flash", "reasoning": true},
    "partner": {"provider": "opencode-go", "model": "deepseek-v4.1-flash", "reasoning": true}
  },
  "agents": false,        // no Shepherdr/herdr board relay here
  "meaning": false,       // no EmbeddingGemma download/index; Alt-s falls back to word search
  "herdrPanel": false
}
```

Command Code GOAT as the Partner instead — it is not a pi-ai provider, so it goes in as an
OpenAI-compatible endpoint (`pair auth login commandcode` above supplies `auth`):

```jsonc
{
  "models": {
    "watcher": {"provider": "opencode-go", "model": "glm-5.3-flash", "reasoning": true},
    "partner": {
      "api": "openai",
      "baseUrl": "https://api.commandcode.ai/provider/v1",
      "model": "z-ai/glm-5.3-flash",
      "auth": "commandcode",
      "compat": {"supportsReasoningEffort": true}   // from `pair doctor --thinking`
    }
  },
  "agents": false,
  "meaning": false,
  "herdrPanel": false
}
```

Switching plans is editing those two entries and saving. What is worth knowing, measured with
`pair doctor` here:

- Do not set `contextWindow`: Pair asks the server (or pi-ai's catalog) and caps at 131072 itself.
- opencode-go's ids come from pi-ai's catalog (`deepseek-v4.1-flash`, `glm-5.3-flash`,
  `kimi-k2.7-code`, free ones like `beam-free`). Every one of them is `reasoning: true`, hence the
  `! watcher … thinks although thinking is off` warning — advisory, not fatal.
- Watcher speed: `glm-5.3-flash` ~1.0–1.6 s, `kimi-k2.7-code` ~1.2 s, `deepseek-v4.1-flash` ~3 s
  (too slow for the per-remark Watcher, fine as the Partner).
- Command Code GOAT: API access is on GOAT and above (the $1 Go plan has none), Anthropic models are
  not on GOAT, and free models can be refused as region-unavailable. It answers OpenAI chat
  completions with tool calls and streaming, which is all Pair asks for.
- Both plans meter: opencode-go has per-model 5-hour/weekly/monthly dollar caps, GOAT ~14
  credits/5 h. The Watcher asks on every candidate remark, so it is the line to watch in `pair stats`.

## The opencode-go patch

`pkgs/pairing-buddy/opencode-session.patch` is required, not cosmetic. OpenCode's gateway refuses any
request without an `x-opencode-session` header:

```
400 {"type":"MissingSessionID","message":"Request is missing x-opencode-session …"}
```

pi-ai only sends it when the caller passes `options.sessionId`, and pairing-buddy never does (its
watcher, note reader, probes and the pi-durable harness all call without one). The patch wraps the
pi-ai model collection in `src/models.mjs` with a proxy that adds one stable per-process id, which
makes `"provider": "opencode-go"` work for both roles. Remove it only after checking upstream.

## Optional, later: the systemd user unit

Not installed by this flake. If starting the daemon by hand becomes annoying, add this to the
home-manager config (nix-tmp, `modules/home/nvim.nix` or a new module) and switch:

```nix
home.packages = [ inputs.nvim-nix.packages.${pkgs.system}.pairing-buddy ];  # `pair doctor`, `pair auth`

systemd.user.services.pairing-buddy = {
  Unit.Description = "pairing-buddy daemon";
  Service = {
    ExecStart = "${inputs.nvim-nix.packages.${pkgs.system}.pairing-buddy}/bin/pair daemon";
    Restart = "on-failure";
    RestartSec = 2;
  };
  Install.WantedBy = [ "default.target" ];
};
```

Notes: `pair daemon` is the foreground mode, which is what a unit wants; this runs `pair daemon`
directly, so systemd does the restarting (`Restart=on-failure`) instead of `pair supervise`. Do not
also run `pair setup` afterwards — it would install its own unit of the same name that points at
`process.execPath` and the script path rather than the store wrapper. `journalctl --user -u
pairing-buddy` then replaces `daemon.log`.

## Upgrading

1. Bump `plugins-pairing-buddy` in `flake.nix` to the new tag and `version` in
   `pkgs/pairing-buddy/default.nix` to match.
2. `nix build .#pairing-buddy`; a `npmDepsHash` mismatch prints the new hash — paste it in.
3. Re-check `pkgs/pairing-buddy/opencode-session.patch` applies (the build fails loudly if not) and
   whether upstream now passes a session id, in which case drop the patch.
4. `pair doctor` again; the plugin and daemon are the same revision by construction, so they cannot
   skew from each other — only from a daemon you started before the switch (restart it).

## Verifying

```sh
nix build .#default && nix build .#pairing-buddy
pnpm typecheck && pnpm lint && pnpm test

pair doctor                    # all green except `service`
nvim                           # :Pair chat, or :Pair start after `pair chat` elsewhere
IS_WORK=Y nvim                 # :Pair absent, no Alt- keys, no socket
```
