local nebula_drift = {
  crust = "#04010f",
  mantle = "#070318",
  base = "#0a0420",
  surface0 = "#1a0e38",
  surface1 = "#32225f",
  surface2 = "#463876",
  overlay0 = "#5c5a88",
  overlay1 = "#7f7dae",
  overlay2 = "#9896c4",
  subtext0 = "#b0aed6",
  subtext = "#c8c6e8",
  text = "#e2e0fa",
  accent = "#7c9bff",
  lavender = "#d58bff",
  pink = "#c77dff",
  cyan = "#57e6f0",
  green = "#66e6a8",
  yellow = "#ffcb6b",
  peach = "#ff9e64",
  red = "#ff5c8d",
}

local folder = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath("config")), "dotfiles")

local function read_theme()
  local read, lines = pcall(vim.fn.readfile, vim.fs.joinpath(folder, "theme.json"))
  local parsed, theme = pcall(vim.json.decode, read and table.concat(lines, "\n") or "{}")
  return vim.tbl_extend("force", nebula_drift, parsed and theme or {})
end

local function apply_theme()
  local theme = read_theme()
  require("catppuccin").setup({
    flavour = "mocha",
    color_overrides = {
      mocha = {
        rosewater = theme.lavender,
        flamingo  = theme.pink,
        pink      = theme.pink,
        mauve     = theme.pink,
        red       = theme.red,
        maroon    = theme.red,
        peach     = theme.peach,
        yellow    = theme.yellow,
        green     = theme.green,
        teal      = theme.cyan,
        sky       = theme.cyan,
        sapphire  = theme.accent,
        blue      = theme.accent,
        lavender  = theme.lavender,
        text      = theme.text,
        subtext1  = theme.subtext,
        subtext0  = theme.subtext0,
        overlay2  = theme.overlay2,
        overlay1  = theme.overlay1,
        overlay0  = theme.overlay0,
        surface2  = theme.surface2,
        surface1  = theme.surface1,
        surface0  = theme.surface0,
        base      = theme.base,
        mantle    = theme.mantle,
        crust     = theme.crust,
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
end

return {
  "catppuccin/nvim",
  name = "catppuccin",
  lazy = false,
  priority = 1000,
  config = function()
    apply_theme()
    vim.uv.new_fs_event():start(folder, {}, vim.schedule_wrap(function(_, file)
      if file == "theme.json" then apply_theme() end
    end))
  end,
}
