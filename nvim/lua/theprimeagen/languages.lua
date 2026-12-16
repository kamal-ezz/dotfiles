-- Mason enables installed servers via mason-lspconfig. Keep large downloads
-- explicit so opening the editor never retries a broken package on startup.
local packages = {
    "gopls", "delve", "vtsls", "tailwindcss-language-server", "rust-analyzer", "lua-language-server",
    "jdtls", "gradle-language-server", "groovy-language-server", "kotlin-lsp",
    "clangd", "omnisharp", "pyright", "intelephense", "taplo", "lemminx",
    "html-lsp", "css-lsp", "json-lsp", "yaml-language-server",
    "astro-language-server", "svelte-language-server", "bash-language-server",
    "gh-actions-language-server", "gitlab-ci-ls", "asm-lsp", "wasm-language-tools",
    "marksman", "prettier", "stylua", "ruff", "shfmt", "clang-format",
}

local function installing(name)
    local lock = vim.fn.stdpath("data") .. "/mason/staging/" .. name .. ".lock"
    return vim.uv.fs_stat(lock) ~= nil
end

vim.api.nvim_create_user_command("DevStatus", function()
    require("lazy").load({ plugins = { "mason.nvim" } })
    local registry = require("mason-registry")
    local rows = {}
    for _, name in ipairs(packages) do
        local status = registry.is_installed(name) and "installed" or "missing"
        if name == "omnisharp" and status == "installed" and vim.fn.executable("dotnet") == 0 then
            status = "needs dotnet"
        end
        if installing(name) then status = "installing" end
        table.insert(rows, string.format("%-27s %s", name, status))
    end
    vim.api.nvim_echo({ { table.concat(rows, "\n") } }, true, {})
end, { desc = "Check development tools" })

vim.api.nvim_create_user_command("DevInstall", function()
    require("lazy").load({ plugins = { "mason.nvim" } })
    local registry = require("mason-registry")
    registry.refresh(vim.schedule_wrap(function()
        local missing = vim.tbl_filter(function(name)
            return not registry.is_installed(name) and not installing(name)
        end, packages)
        if #missing == 0 then
            vim.notify("All development tools are installed or installing")
        else
            vim.cmd("MasonInstall " .. table.concat(missing, " "))
        end
    end))
end, { desc = "Install missing language servers and formatters" })

vim.filetype.add({
    filename = {
        [".gitlab-ci.yml"] = "yaml.gitlab",
        [".gitlab-ci.yaml"] = "yaml.gitlab",
        [".prettierignore"] = "gitignore",
        [".eslintignore"] = "gitignore",
        [".npmignore"] = "gitignore",
    },
    extension = { wat = "wat" },
    pattern = {
        [".*/%.gitlab/ci/.*%.ya?ml"] = "yaml.gitlab",
        [".*%.asm"] = { "asm", { priority = -math.huge } },
        [".*%.conf"] = { "conf", { priority = -math.huge } },
    },
})
vim.treesitter.language.register("ini", "dosini")
vim.treesitter.language.register("yaml", "yaml.gitlab")
vim.treesitter.language.register("json", "jsonc")

vim.lsp.config("gradle_ls", { workspace_required = true })
vim.lsp.config("jsonls", { settings = { json = { validate = { enable = true } } } })

-- Pass arguments directly to the CLI. Use project wrappers when available.
local function terminal_command(name, executable, wrapper, markers)
    vim.api.nvim_create_user_command(name, function(opts)
        local root = (wrapper and vim.fs.root(0, wrapper)) or vim.fs.root(0, markers) or vim.fn.getcwd()
        local program = executable
        if wrapper and vim.fn.executable(root .. "/" .. wrapper) == 1 then
            program = root .. "/" .. wrapper
        end
        if vim.fn.executable(program) == 0 then
            vim.notify(program .. " is missing or not executable", vim.log.levels.ERROR)
            return
        end
        vim.cmd("botright 14new")
        vim.fn.jobstart(vim.list_extend({ program }, opts.fargs), { term = true, cwd = root })
        vim.cmd.startinsert()
    end, { nargs = "*", desc = "Run " .. executable .. " in the project terminal" })
end

terminal_command("Maven", "mvn", "mvnw", { "mvnw", ".mvn", "pom.xml" })
terminal_command("Gradle", "gradle", "gradlew", { "gradlew", "settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts" })
terminal_command("Gh", "gh", nil, { ".git" })
terminal_command("Glab", "glab", nil, { ".git" })

return packages
