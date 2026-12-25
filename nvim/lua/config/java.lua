local memory_limit = require("config.memory_limit")

return {
  cmd = function(dispatchers, config)
    local root = config.root_dir or vim.fn.getcwd()
    local data = vim.fn.stdpath("cache") .. "/jdtls/workspace/" .. vim.fs.basename(root)
      .. "-" .. vim.fn.sha256(root):sub(1, 8)
    return vim.lsp.rpc.start(memory_limit("2G", "256M", {
      "jdtls", "--jvm-arg=-Xms128m", "--jvm-arg=-Xmx1G", "-data", data,
    }), dispatchers, { cwd = root, env = config.cmd_env })
  end,
}
