local M = {}

M.nocode = function()
  return vim.fn.exists 'g:vscode' == 0
end

--- Whether this machine is the work one, from IS_WORK=Y. The inverse of `nowork` above, which is the
--- predicate the older gates use; read it before adding a third gate.
M.is_work = function()
  local value = vim.env.IS_WORK
  if value == nil or value == '' then
    return false
  end
  local lowered = value:lower()
  return lowered == 'y' or lowered == 'yes' or lowered == '1' or lowered == 'true'
end

M.nowork = function()
  return os.getenv 'IS_WORK' == 'Y'
end

return M
