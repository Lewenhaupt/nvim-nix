# This is the help for the nixCats lazy wrapper

Or well, most of the help for it. There is also help for it at [:h nixCats.luaUtils](https://nixcats.org/nixCats_luaUtils.html)

It is the entirety of [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) with very few changes, but uses nixCats to download everything

enter a new directory then run:

`nix flake init -t github:BirdeeHub/nixCats-nvim#kickstart-nvim`

then to build, `nix build .`

and the result will be found at `./result/bin/nvim`

It also can work without any nix whatsoever.
It has been adapted such that it works either way!

All notes about the lazy wrapper are in comments that begin with the string: `NOTE: nixCats:` so to find all of the info, search for that.

## TypeScript / JavaScript LSP

- [docs/typescript-lsp.md](docs/typescript-lsp.md) — which language server attaches when (`tsc`/tsgo for
  TypeScript ≥ 6 projects, `vtsls` for TS 5.x), the per-platform binaries, the tsconfig diagnostics
  tsgo reports, file watching, and the `vim.g.ts_lsp_force_*` overrides.
- [docs/vtsls-root-resolution.md](docs/vtsls-root-resolution.md) — the monorepo/workspace root
  resolver used when `vtsls` is the selected server.

## AI

- [docs/pairing-buddy.md](docs/pairing-buddy.md) — the pairing-buddy plugin and its `pair` daemon
  (`pkgs/pairing-buddy`): work-machine gating, running the daemon by hand instead of a service, the
  opencode-go / Command Code GOAT model config, and why opencode-go needs a patch.
