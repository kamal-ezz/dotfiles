return {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    keys = {
        { "<leader>pc", desc = "Command palette" },
        { "<leader>pg", desc = "Live search in files" },
        { "<leader>pb", desc = "Switch open files" },
        { "<leader>po", desc = "Recent files" },
        { "<leader>vo", desc = "File outline" },
        { "<leader>vs", desc = "Search workspace symbols" },
        { "<leader>pf", desc = "Find file" },
        { "<C-p>", desc = "Quick open" },
        { "<leader>pws", desc = "Search for word under cursor" },
        { "<leader>pWs", desc = "Search for WORD under cursor" },
        { "<leader>ps", desc = "Search in files" },
        { "<leader>vh", desc = "Search help" },
        { "<leader>gb", desc = "Branches" },
        { "<leader>gc", desc = "Commits" },
        { "<leader>gh", desc = "History of this file" },
    },

    -- Prime pins 0.1.5, from 2023; take the latest release instead
    version = "*",

    dependencies = {
        "nvim-lua/plenary.nvim"
    },

    config = function()
        require('telescope').setup({})

        local preview_utils = require("telescope.previewers.utils")
        preview_utils.ts_highlighter = function(bufnr, ft)
            local lang = vim.treesitter.language.get_lang(ft) or ft
            if not lang or lang == "" then
                return false
            end

            return pcall(vim.treesitter.start, bufnr, lang)
        end

        local builtin = require('telescope.builtin')
        local function picker(key, action, desc)
            vim.keymap.set("n", key, action, { desc = desc })
        end
        picker("<leader>pc", builtin.commands, "Command palette")
        picker("<leader>pg", builtin.live_grep, "Live search in files")
        picker("<leader>pb", builtin.buffers, "Switch open files")
        picker("<leader>po", builtin.oldfiles, "Recent files")
        picker("<leader>vo", builtin.lsp_document_symbols, "File outline")
        picker("<leader>vs", builtin.lsp_dynamic_workspace_symbols, "Search workspace symbols")
        vim.keymap.set('n', '<leader>pf', builtin.find_files, { desc = 'Find file' })
        vim.keymap.set('n', '<C-p>', function()
            if vim.fs.root(vim.fn.getcwd(), '.git') then
                builtin.git_files({ show_untracked = true })
            else
                builtin.find_files()
            end
        end, { desc = 'Quick open' })
        vim.keymap.set('n', '<leader>pws', function()
            local word = vim.fn.expand("<cword>")
            builtin.grep_string({ search = word })
        end, { desc = 'Search for word under cursor' })
        vim.keymap.set('n', '<leader>pWs', function()
            local word = vim.fn.expand("<cWORD>")
            builtin.grep_string({ search = word })
        end, { desc = 'Search for WORD under cursor' })
        vim.keymap.set('n', '<leader>ps', function()
            builtin.grep_string({ search = vim.fn.input("Grep > ") })
        end, { desc = 'Search in files' })
        vim.keymap.set('n', '<leader>vh', builtin.help_tags, { desc = 'Search help' })

        -- Enter shows the commit, through Fugitive. Telescope's default checks
        -- it out, which in the file's history overwrites uncommitted work.
        local function show_commit(command)
            return function(prompt_bufnr)
                local commit = require('telescope.actions.state').get_selected_entry()
                require('telescope.actions').close(prompt_bufnr)
                if commit then
                    vim.cmd(command .. ' ' .. commit.value)
                end
            end
        end
        local function on_enter(command)
            return {
                attach_mappings = function()
                    require('telescope.actions').select_default:replace(show_commit(command))
                    return true
                end
            }
        end
        vim.keymap.set('n', '<leader>gb', builtin.git_branches, { desc = 'Branches' })
        vim.keymap.set('n', '<leader>gc', function()
            builtin.git_commits(on_enter('Gedit'))
        end, { desc = 'Commits' })
        vim.keymap.set('n', '<leader>gh', function()
            builtin.git_bcommits(on_enter('Gvdiffsplit'))
        end, { desc = 'History of this file' })
    end
}

