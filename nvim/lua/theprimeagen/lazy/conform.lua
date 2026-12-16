return {
	"stevearc/conform.nvim",
    cmd = "ConformInfo",
    keys = { { "<leader>f", desc = "Format file" } },
	opts = {},
	config = function()
		-- Prime formats on save; here only <leader>f formats, so saving one of
		-- the hand-aligned Hyprland Lua files doesn't reformat it.
		require("conform").setup({
			formatters_by_ft = {
				c = { "clang-format" },
				cpp = { "clang-format" },
				lua = { "stylua" },
				go = { "gofmt" },
				odin = { "odinfmt" },
				javascript = { "prettier" },
				typescript = { "prettier" },
                javascriptreact = { "prettier" },
                typescriptreact = { "prettier" },
                html = { "prettier" },
                css = { "prettier" },
                scss = { "prettier" },
                jsonc = { "prettier" },
                yaml = { "prettier" },
                markdown = { "prettier" },
                python = { "ruff_format" },
                sh = { "shfmt" },
                bash = { "shfmt" },
				json = { "prettier" },
				elixir = { "mix" },
			},
			formatters = {
				["clang-format"] = {
					prepend_args = { "-style=file", "-fallback-style=LLVM" },
				},
			},
		})

		vim.keymap.set("n", "<leader>f", function()
			require("conform").format({ bufnr = 0, timeout_ms = 5000, lsp_format = "fallback" })
		end, { desc = "Format file" })
	end,
}
