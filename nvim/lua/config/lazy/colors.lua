return {
  "catppuccin/nvim",
  name = "catppuccin",
  lazy = false,
  priority = 1000,
  config = function()
    require("catppuccin").setup({
      flavour = "mocha",
      color_overrides = {
        mocha = {
          rosewater = "#d58bff",
          flamingo  = "#c77dff",
          pink      = "#c77dff",
          mauve     = "#c77dff",
          red       = "#ff5c8d",
          maroon    = "#ff5c8d",
          peach     = "#ff9e64",
          yellow    = "#ffcb6b",
          green     = "#66e6a8",
          teal      = "#57e6f0",
          sky       = "#57e6f0",
          sapphire  = "#7c9bff",
          blue      = "#7c9bff",
          lavender  = "#d58bff",
          text      = "#e2e0fa",
          subtext1  = "#c8c6e8",
          subtext0  = "#b0aed6",
          overlay2  = "#9896c4",
          overlay1  = "#7f7dae",
          overlay0  = "#5c5a88",
          surface2  = "#463876",
          surface1  = "#32225f",
          surface0  = "#1a0e38",
          base      = "#0a0420",
          mantle    = "#070318",
          crust     = "#04010f",
        },
      },
      transparent_background = true,
      float = { transparent = true },
      no_italic = true,
      custom_highlights = function(colors)
        return { NvimTreeExecFile = { fg = colors.text } }
      end,
    })
    vim.cmd.colorscheme("catppuccin")
  end,
}
