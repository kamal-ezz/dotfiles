local lua_settings = {
  runtime = { version = "LuaJIT" },
  diagnostics = { globals = { "vim" } },
  format = {
    enable = true,
    defaultConfig = { indent_style = "space", indent_size = "2" },
  },
}

local function install_when_needed(disabled)
  local registry = require("mason-registry")
  local languages = require("config.languages")
  local tried = {}

  local function install(filetype)
    local servers = require("mason-lspconfig").get_mappings().package_to_lspconfig
    for _, package in ipairs(languages.packages) do
      local server = servers[package]
      local config = server and vim.lsp.config[server]
      if config and not tried[package] and not vim.tbl_contains(disabled, server)
        and vim.tbl_contains(config.filetypes or {}, filetype) then
        tried[package] = true
        local ok, found = pcall(registry.get_package, package)
        if ok and not found:is_installed() and not found:is_installing() then
          vim.notify("Installing " .. package)
          found:install({ version = languages.versions[package] }, function(success)
            if not success then
              vim.schedule(function()
                vim.notify("Couldn't install " .. package .. ", see :MasonLog", vim.log.levels.WARN)
              end)
            end
          end)
        end
      end
    end
  end

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("InstallServers", { clear = true }),
    callback = function(event)
      if vim.bo[event.buf].buftype == "" and #vim.api.nvim_list_uis() > 0 then
        registry.refresh(vim.schedule_wrap(function() install(event.match) end))
      end
    end,
  })
end

local function setup()
  vim.lsp.config("*", {
    capabilities = vim.tbl_deep_extend(
      "force",
      vim.lsp.protocol.make_client_capabilities(),
      require("cmp_nvim_lsp").default_capabilities()
    ),
  })

  lua_settings.workspace = {
    library = vim.list_extend(vim.api.nvim_get_runtime_file("", true), { "/usr/share/hypr/stubs" }),
    checkThirdParty = false,
  }
  vim.lsp.config("lua_ls", { settings = { Lua = lua_settings } })

  vim.lsp.config("tailwindcss", require("config.tailwind"))
  vim.lsp.config("jdtls", require("config.java"))
  vim.lsp.config("kotlin_lsp", require("config.kotlin"))

  local disabled = {}
  if vim.fn.executable("dotnet") == 0 then
    table.insert(disabled, "omnisharp")
  end
  if vim.fn.executable("java") == 0 then
    vim.list_extend(disabled, { "jdtls", "gradle_ls", "groovyls" })
  end

  require("fidget").setup({})
  require("mason-lspconfig").setup({
    automatic_enable = { exclude = disabled },
  })
  install_when_needed(disabled)

  vim.diagnostic.config({
    virtual_lines = { current_line = true },
    float = {
      focusable = false,
      style = "minimal",
      border = "rounded",
      source = true,
      header = "",
      prefix = "",
    },
  })
end

return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    "williamboman/mason.nvim",
    "williamboman/mason-lspconfig.nvim",
    "hrsh7th/cmp-nvim-lsp",
    "j-hui/fidget.nvim",
  },
  config = setup,
}
