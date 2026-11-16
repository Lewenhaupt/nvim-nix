-- pairing-buddy: an AI pair programmer (daemon + plugin). Its daemon is pkgs.pairing-buddy
-- (see pkgs/pairing-buddy/default.nix and flake.nix); the plugin talks to it over a unix socket.
--
-- Personal only. Pair reads your file, your terminals, your searches and your jumps, keeps
-- conversations in ~/.local/state/pairing-buddy, and sends code to the model endpoint you configure —
-- here a personal subscription. So it is off wherever IS_WORK marks the machine, and PAIR_DISABLE=1
-- turns it off anywhere (lazy then never loads plugin/pair.lua: no :Pair, no Alt keys, no connect).
--
-- The daemon needs `pair setup` once, and the model config is deliberately NOT in nix: it lives in
-- ~/.config/pairing-buddy/config.json (written by `pair setup`), which the daemon re-reads on save, so
-- switching between an opencode-go and a commandcode GOAT plan is an edit, no restart and no rebuild.
local utils = require 'utils.init'

return {
  'makefunstuff/pairing-buddy',
  main = 'pair', -- lazy calls require('pair').setup(opts)
  lazy = false, -- the plugin's own plugin/pair.lua has to run at startup
  dependencies = {
    -- nix names it semantic-grep-nvim; lazy would derive semantic-grep.nvim from the URL and
    -- try to clone it, so name it explicitly.
    { 'makefunstuff/semantic-grep.nvim', name = 'semantic-grep-nvim' },
  },
  enabled = require('nixCatsUtils').enableForCategory 'ai' and not utils.is_work() and vim.env.PAIR_DISABLE ~= '1',
  opts = { auto_connect = true },
}
