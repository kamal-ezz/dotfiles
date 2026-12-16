return {
    {
        "nvim-treesitter/nvim-treesitter",
        build = ":TSUpdate",
        lazy = false,
        init = function()
            vim.api.nvim_create_user_command("DevParsers", function()
                require("nvim-treesitter").install({
                    "lua", "vim", "vimdoc", "query", "javascript", "typescript",
                    "tsx", "html", "css", "json", "gitignore", "java",
                    "groovy", "kotlin", "properties", "rust", "toml", "c",
                    "cpp", "cmake", "make", "c_sharp", "asm", "llvm",
                    "scss", "svelte", "astro", "python", "php", "bash",
                    "zsh", "yaml", "ini", "csv", "xml", "markdown",
                    "markdown_inline", "go",
                })
            end, { desc = "Install development syntax parsers" })
            local group = vim.api.nvim_create_augroup("ThePrimeagenTreesitter", { clear = true })
            vim.api.nvim_create_autocmd("FileType", {
                group = group,
                callback = function(event)
                    if vim.bo[event.buf].buftype ~= "" then
                        return
                    end

                    pcall(vim.treesitter.start, event.buf)
                end,
            })
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter-textobjects",
        opts = { select = { lookahead = true } },
        keys = {
            { "af", function()
                require("nvim-treesitter-textobjects.select").select_textobject("@function.outer", "textobjects")
            end, mode = { "x", "o" }, desc = "Around function" },
            { "if", function()
                require("nvim-treesitter-textobjects.select").select_textobject("@function.inner", "textobjects")
            end, mode = { "x", "o" }, desc = "Inside function" },
        },
    },
}
