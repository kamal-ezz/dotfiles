return {
    "MeanderingProgrammer/render-markdown.nvim",
    cmd = "RenderMarkdown",
    opts = { enabled = false },
    keys = {
        { "<leader>mp", "<cmd>RenderMarkdown toggle<CR>", ft = "markdown", desc = "Toggle Markdown preview" },
    },
}
