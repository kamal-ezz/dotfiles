local modes = {
  n = "Normal", i = "Insert", v = "Select", V = "Select lines", ["\22"] = "Select block",
  s = "Select", S = "Select lines", ["\19"] = "Select block",
  R = "Replace", c = "Command", r = "Waiting", ["!"] = "Running", t = "Terminal",
}

local tools = { NvimTree = true, TelescopePrompt = true, trouble = true, undotree = true }

local function editing()
  return not tools[vim.bo.filetype] and vim.bo.buftype ~= "terminal"
end

local function mode()
  return modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or "Normal"
end

local function file()
  local path = vim.api.nvim_buf_get_name(0)
  local name = path == "" and "New file" or vim.fn.fnamemodify(path, ":~:."):gsub("%%", "%%%%")
  if vim.bo.modified then return name .. "  (unsaved)" end
  if vim.bo.readonly or not vim.bo.modifiable then return name .. "  (read only)" end
  return name
end

local function recording()
  local register = vim.fn.reg_recording()
  return register ~= "" and "Recording macro " .. register or ""
end

local function problems(severity, one, many)
  return function()
    local count = #vim.diagnostic.get(0, { severity = severity })
    return count == 0 and "" or count .. " " .. (count == 1 and one or many)
  end
end

local function position()
  return "Line " .. vim.fn.line(".") .. " of " .. vim.fn.line("$")
end

local function configure()
  local colors = require("catppuccin.palettes").get_palette()
  local function section(color)
    return {
      a = { fg = colors.crust, bg = color, gui = "bold" },
      b = { fg = colors.overlay1, bg = "NONE" },
      c = { fg = colors.overlay1, bg = "NONE" },
    }
  end
  local severity = vim.diagnostic.severity

  require("lualine").setup({
    options = {
      theme = {
        normal = section(colors.blue),
        insert = section(colors.green),
        visual = section(colors.mauve),
        replace = section(colors.red),
        command = section(colors.peach),
        terminal = section(colors.teal),
        inactive = section(colors.surface1),
      },
      globalstatus = true,
      section_separators = "",
      component_separators = "",
    },
    sections = {
      lualine_a = { mode },
      lualine_b = {
        { file, cond = editing, color = { fg = colors.blue, gui = "bold" } },
      },
      lualine_c = {
        { recording, color = { fg = colors.peach } },
        { problems(severity.ERROR, "error", "errors"), color = { fg = colors.red }, cond = editing },
        { problems(severity.WARN, "warning", "warnings"), color = { fg = colors.yellow }, cond = editing },
      },
      lualine_x = { { "branch", icon = "", fmt = function(name) return name ~= "" and "Branch " .. name or "" end } },
      lualine_y = { { "filetype", cond = editing } },
      lualine_z = { { position, cond = editing, color = { fg = colors.overlay1, bg = "NONE", gui = "NONE" } } },
    },
  })
end

return {
  "nvim-lualine/lualine.nvim",
  event = "VeryLazy",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  init = function()
    vim.opt.laststatus = 3
    vim.opt.showmode = false
  end,
  config = function()
    configure()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("StatuslineColors", { clear = true }),
      callback = configure,
    })
  end,
}
