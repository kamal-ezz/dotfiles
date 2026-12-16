local cmd = { "tailwindcss-language-server", "--stdio" }

-- Include the server's child processes in the limit. A V8 heap limit alone
-- does not cover native allocations or file buffers.
if vim.fn.executable("systemd-run") == 1 and vim.fn.executable("systemctl") == 1
    and vim.uv.fs_stat((vim.env.XDG_RUNTIME_DIR or "") .. "/systemd/private") then
    cmd = vim.list_extend({
        "systemd-run", "--user", "--scope", "--quiet",
        "-p", "MemoryMax=1G", "-p", "MemorySwapMax=128M", "--",
    }, cmd)
end

-- A Git root alone is not evidence that a project uses Tailwind.
local function project_root(buf, on_dir)
    local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
    while dir and dir ~= "" do
        for _, ext in ipairs({ "js", "cjs", "mjs", "ts", "mts", "cts" }) do
            if vim.uv.fs_stat(dir .. "/tailwind.config." .. ext) then return on_dir(dir) end
        end
        local manifest = dir .. "/package.json"
        if vim.fn.filereadable(manifest) == 1 then
            local ok, data = pcall(function()
                return vim.json.decode(table.concat(vim.fn.readfile(manifest), "\n"))
            end)
            if ok and type(data) == "table" then
                for _, field in ipairs({ "dependencies", "devDependencies", "peerDependencies" }) do
                    if type(data[field]) == "table" and data[field].tailwindcss then return on_dir(dir) end
                end
            end
        end
        if vim.uv.fs_stat(dir .. "/.git") then return end
        local parent = vim.fs.dirname(dir)
        if parent == dir then return end
        dir = parent
    end
end

return {
    root_dir = project_root,
    workspace_required = true,
    cmd = cmd,
    cmd_env = { NODE_OPTIONS = "--max-old-space-size=640" },
    filetypes = { "html", "css", "scss", "javascript", "javascriptreact", "typescript",
        "typescriptreact", "vue", "svelte", "astro", "heex" },
    before_init = function(_, config)
        local root = config.root_dir
        if not root then return end
        local css = root .. "/src/index.css"
        if vim.fn.filereadable(css) == 1 then
            local header = table.concat(vim.fn.readfile(css, "", 20), "\n")
            if header:find([=[@import%s+["']tailwindcss["']]=]) then
                config.settings.tailwindCSS.experimental = { configFile = "src/index.css" }
            end
        end
    end,
    settings = {
        tailwindCSS = {
            files = {
                exclude = {
                    "**/.git/**", "**/.hg/**", "**/.svn/**", "**/node_modules/**",
                    "**/.yarn/**", "**/.venv/**", "**/venv/**", "**/.next/**",
                    "**/.parcel-cache/**", "**/.svelte-kit/**", "**/.turbo/**",
                    "**/__pycache__/**", "**/target/**", "**/build/**", "**/dist/**",
                    "**/electron-dist/**", "**/coverage/**", "**/test-results/**",
                },
            },
        },
    },
}
