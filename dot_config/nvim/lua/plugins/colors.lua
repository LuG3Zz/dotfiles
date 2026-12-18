-- 主题：所有主题的 opts 集中在这里（唯一来源，勿在别处重复 setup）。
-- 各主题均懒加载：:colorscheme <name> 时由 lazy.nvim 的 ColorSchemePre
-- 自动加载（按 colors/<name>.lua 匹配，见 config/theme.lua），
-- 因此永远只加载当前主题，切换到哪个才加载哪个。

return {
  -- 禁用 LazyVim 默认的 tokyonight
  { "folke/tokyonight.nvim", enabled = false },

  {
    "ellisonleao/gruvbox.nvim",
    lazy = true,
    opts = {
      transparent_mode = true,
      contrast = "soft",
      italic = { strings = false, comments = false },
      overrides = {},
    },
  },

  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = true,
    opts = {
      flavour = "mocha",
      transparent_background = true,
      no_italic = true,
      integrations = {
        treesitter = true,
        snacks = true,
        mini = true,
        blink_cmp = true,
      },
    },
  },

  -- NvChad 的 base46 主题引擎（不依赖 NvChad），lazy：用 :colorscheme base46-* 时才加载
  {
    "duxlabs-dev/base46",
    lazy = true,
    opts = {
      transparency = true, -- 跟随当前透明背景风格
      term_colors = false, -- 终端 16 色交给 DMS/alacritty 管理，别让主题覆盖
    },
  },

  -- 应用持久化主题：覆盖 LazyVim 的 colorscheme 函数（默认要求 tokyonight）。
  -- LazyVim/LazyVim 是第一个 start 插件，此时 lazy.nvim 已完成 spec 解析。
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("config.theme").apply(require("config.theme").saved())
      end,
    },
  },
}
