local M = {}

M.nocode = function()
  return vim.fn.exists 'g:vscode' == 0
end

--- Whether this machine is the work one, from IS_WORK=Y.
M.is_work = function()
  local value = vim.env.IS_WORK
  if value == nil or value == '' then
    return false
  end
  local lowered = value:lower()
  return lowered == 'y' or lowered == 'yes' or lowered == '1' or lowered == 'true'
end

--- "Away from work": the predicate the older gates use (amazonq, the gopls/pyright/rust_analyzer and
--- rnix/nil_ls gates in init.lua and lsp.lua). Those committed with it read it as "enabled outside
--- work", but it used to be `IS_WORK == 'Y'`, i.e. the exact opposite, which enabled them at work and
--- disabled them at home. It is now the inverse of `is_work`.
M.nowork = function()
  return not M.is_work()
end

return M
