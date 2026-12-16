-- Not in Prime's config: the git changes in the open file, beside the line
-- numbers. Fugitive (<leader>gs) handles the rest.
return {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPost", "BufNewFile" },
    version = "*",
    config = function()
        local gitsigns = require("gitsigns")

        gitsigns.setup()

        -- Global, not set per file in on_attach: keys added to a file after
        -- which-key's hold its board back for a second.
        local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { desc = desc })
        end

        -- In a diff, ]c and [c keep Vim's own meaning.
        local function jump(key, direction, desc)
            map("n", key, function()
                if vim.wo.diff then
                    vim.cmd.normal({ vim.v.count1 .. key, bang = true })
                else
                    gitsigns.nav_hunk(direction)
                end
            end, desc)
        end
        jump("]c", "next", "Next change")
        jump("[c", "prev", "Previous change")

        map("n", "<leader>hs", gitsigns.stage_hunk, "Stage")
        map("n", "<leader>hr", gitsigns.reset_hunk, "Undo")
        map("v", "<leader>hs", function()
            gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Stage selected lines")
        map("v", "<leader>hr", function()
            gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Undo selected lines")
        map("n", "<leader>hp", gitsigns.preview_hunk, "Preview")
        map("n", "<leader>hb", function()
            gitsigns.blame_line({ full = true })
        end, "Who changed this line")
    end
}
