local panels = { r = "repl", s = "stacks", w = "watches", b = "breakpoints", S = "scopes", c = "console" }
local keys, layouts = {}, {}
for key, name in pairs(panels) do
    local index = #layouts + 1
    layouts[index] = { elements = { name }, position = "right", size = 40 }
    keys[index] = { "<leader>d" .. key, function()
        require("dapui").toggle(index)
    end, desc = "Debug " .. name }
end

return {
    {
        "mfussenegger/nvim-dap",
        cmd = { "DapContinue", "DapToggleBreakpoint", "DapTerminate", "DapNew" },
        keys = {
            { "<F5>", function() require("dap").continue() end, desc = "Start or continue debugging" },
            { "<F8>", function() require("dap").continue() end, desc = "Continue debugging" },
            { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
            { "<F10>", function() require("dap").step_over() end, desc = "Step over" },
            { "<F11>", function() require("dap").step_into() end, desc = "Step into" },
            { "<F12>", function() require("dap").step_out() end, desc = "Step out" },
            { "<leader>b", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
            { "<leader>B", function()
                require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
            end, desc = "Conditional breakpoint" },
        },
        dependencies = { "leoluz/nvim-dap-go" },
        config = function()
            require("dap-go").setup({ delve = { path = vim.fn.exepath("dlv") ~= "" and "dlv"
                or vim.fn.stdpath("data") .. "/mason/bin/dlv" } })
        end,
    },
    {
        "rcarriga/nvim-dap-ui",
        dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
        keys = keys,
        config = function()
            local dap, ui = require("dap"), require("dapui")
            ui.setup({ layouts = layouts })
            dap.listeners.before.event_terminated.close_ui = function() ui.close() end
            dap.listeners.before.event_exited.close_ui = function() ui.close() end
        end,
    },
}
