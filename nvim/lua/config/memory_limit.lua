local supported = vim.fn.executable("systemd-run") == 1 and vim.fn.executable("systemctl") == 1
  and vim.uv.fs_stat((vim.env.XDG_RUNTIME_DIR or "") .. "/systemd/private") ~= nil

return function(memory, swap, cmd)
  if not supported then return cmd end
  return vim.list_extend({
    "systemd-run", "--user", "--scope", "--quiet",
    "-p", "MemoryMax=" .. memory, "-p", "MemorySwapMax=" .. swap, "--",
  }, cmd)
end
