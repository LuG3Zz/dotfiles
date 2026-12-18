-- lua/config/theme.lua — 主题持久化与循环切换
--
-- 主题的 opts 只放 lua/plugins/colors.lua（唯一来源，这里不做任何 setup）。
-- :colorscheme <name> 时 lazy.nvim 会通过 ColorSchemePre 按需加载对应插件
-- （按 colors/<name>.lua 匹配）。注意：系统 runtime 自带的同名配色
-- （如 catppuccin.vim）会让 ColorSchemePre 提前返回而不加载插件，
-- 所以 M.apply 先显式走一遍 lazy 的加载器，再应用配色。

local M = {}

-- 循环顺序。catppuccin 应用后 colors_name 是 "catppuccin-mocha" 这类
-- 带 flavour 后缀的名字，匹配时按前缀处理（见 M.toggle）
local themes = { "gruvbox", "catppuccin", "base46-gruvbox" }

--- 读取持久化的主题名（默认 gruvbox）
---@return string
function M.saved()
  local ok, lines = pcall(vim.fn.readfile, vim.fn.stdpath("state") .. "/theme")
  if ok and lines and lines[1] and lines[1] ~= "" then
    return lines[1]
  end
  return themes[1]
end

--- 持久化主题名
---@param name string
function M.save(name)
  vim.fn.writefile({ name }, vim.fn.stdpath("state") .. "/theme")
end

--- 应用主题（加载交给 lazy.nvim 按需完成）
---@param name string gruvbox / catppuccin / base46-xxx ...
function M.apply(name)
  -- 与 lazy.nvim loader.colorscheme 相同的匹配方式（colors/<name>.lua|vim），
  -- 但跳过它"系统里已有同名配色"的检查
  local ok, Loader = pcall(require, "lazy.core.loader")
  if ok then
    local Config = require("lazy.core.config")
    for _, plugin in pairs(Config.plugins) do
      if not plugin._.loaded then
        for _, ext in ipairs({ "lua", "vim" }) do
          if vim.uv.fs_stat(plugin.dir .. "/colors/" .. name .. "." .. ext) then
            pcall(Loader.load, plugin, { colorscheme = name })
            break
          end
        end
      end
    end
  end
  pcall(vim.cmd.colorscheme, name)
end

--- 循环切换主题并持久化；当前主题不在列表里（如 DMS 的 "dms"）时切回第一个
function M.toggle()
  local current = vim.g.colors_name or themes[1]
  local idx
  for i, name in ipairs(themes) do
    if current == name or current:sub(1, #name + 1) == name .. "-" then
      idx = i
      break
    end
  end
  local next_name = idx and themes[(idx % #themes) + 1] or themes[1]
  M.apply(next_name)
  -- 持久化由下面的 ColorScheme 自动命令完成：切换失败时不会误写记录
  vim.notify("Theme: " .. next_name, vim.log.levels.INFO)
end

--- 由 colors_name / colorscheme 命令名推导可持久化名
--- （catppuccin 应用后是 "catppuccin-mocha" 这类带 flavour 的名字，去掉后缀）
local function normalize(name)
  for _, t in ipairs(themes) do
    if name == t or name:sub(1, #t + 1) == t .. "-" then
      return t
    end
  end
  return name
end

-- 任何一次成功的 :colorscheme <name> 都自动持久化。
-- 只有配色真正应用后才会触发 ColorScheme，因此 :colorscheme 写错名字
-- 或加载失败时不会覆盖已保存的主题。
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("UserThemePersist", { clear = true }),
  callback = function(ev)
    M.save(normalize(ev.match))
  end,
})

return M
