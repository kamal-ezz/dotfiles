return {
    "nvim-neotest/neotest",
    keys = {
        { "<leader>tr", function()
            require("neotest").run.run({
                suite = false,
                testify = true,
            })
        end, desc = "Run nearest test" },
        { "<leader>tv", function()
            require("neotest").summary.toggle()
        end, desc = "Test summary" },
        { "<leader>ts", function()
            require("neotest").run.run({
                suite = true,
                testify = true,
            })
        end, desc = "Run test suite" },
        { "<leader>td", function()
            require("neotest").run.run({
                suite = false,
                testify = true,
                strategy = "dap",
            })
        end, desc = "Debug nearest test" },
        { "<leader>to", function()
            require("neotest").output.open()
        end, desc = "Show test output" },
        { "<leader>ta", function()
            require("neotest").run.run(vim.fn.getcwd())
        end, desc = "Run all tests in this folder" },
    },
    dependencies = {
        "nvim-neotest/nvim-nio",
        "nvim-lua/plenary.nvim",
        "antoinemadec/FixCursorHold.nvim",
        "nvim-treesitter/nvim-treesitter",
        "fredrikaverpil/neotest-golang",
        "leoluz/nvim-dap-go",
    },
    config = function()
        require("neotest").setup({
            adapters = {
                require("neotest-golang")({
                    dap = { justMyCode = false },
                }),
            },
        })
    end,
}
