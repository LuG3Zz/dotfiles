-- 编辑增强：LazyVim 之外的补充（mini.ai/pairs/comment、surround、dial
-- 由 LazyVim 核心/extra 提供，这里只放缺的）

return {
  -- ====== 选区火焰扩散 ======
  {
    "sustech-data/wildfire.nvim",
    event = "VeryLazy",
    opts = {
      filetype_exclude = { "qf", "snacks_dashboard" },
      keymaps = {
        init_selection = "==",
        node_incremental = "==",
        node_decremental = "<BS>",
      },
    },
  },

  -- ====== 多光标（按键触发加载；插件的全部映射在加载后自动生效）======
  -- 0.13 内置多光标（Q/zq/q= 等）仍原生可用，主力是这里
  {
    "yaocccc/visual-multi.nvim",
    keys = {
      { "<C-n>", mode = { "n", "x" }, desc = "Multi-cursor: select word" },
    },
  },

  -- ====== 光标动画 ======
  {
    "sphamba/smear-cursor.nvim",
    opts = {
      stiffness = 0.7,
      trailing_stiffness = 0.5,
      distance_stop_animating = 0.5,
    },
  },

  -- ====== 彩色窗口分隔线 ======
  { "nvim-zh/colorful-winsep.nvim", event = { "WinNew" }, opts = {} },

  -- ====== 行移动 ======
  {
    "nvim-mini/mini.move",
    opts = {
      mappings = {
        left = "<M-h>",
        right = "<M-l>",
        down = "<M-j>",
        up = "<M-k>",
      },
    },
  },

  -- ====== 行尾空格 ======
  { "nvim-mini/mini.trailspace", event = { "BufReadPost", "BufNewFile" }, opts = {} },

  -- ====== 颜色/模式高亮 ======
  {
    "nvim-mini/mini.hipatterns",
    event = { "BufReadPre", "BufNewFile" },
    opts = function()
      local hp = require("mini.hipatterns")
      return {
        highlighters = { hex_color = hp.gen_highlighter.hex_color() },
      }
    end,
  },

  -- ====== 光标下单词高亮 ======
  { "nvim-mini/mini.cursorword", event = { "BufReadPost", "BufNewFile" }, opts = {} },

  -- ====== 撤销树 ======
  {
    "mbbill/undotree",
    keys = {
      { "<leader>uu", "<cmd>UndotreeToggle<cr>", desc = "Undo tree" },
    },
  },

  -- ====== 折叠增强 ======
  {
    "kevinhwang91/nvim-ufo",
    dependencies = { "kevinhwang91/promise-async" },
    event = "BufReadPost",
    -- foldlevel = 99 统一在 config/options.lua 设置，避免两处维护
    opts = {
      provider_selector = function(bufnr, _, buftype)
        -- ufo 返回值只支持 {main, fallback} 两个源，超过两个会直接报错
        -- 当前 buffer 有支持 foldingRange 的 LSP → lsp 优先、treesitter 兜底；
        -- 否则 → treesitter 优先、indent 兜底
        local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/foldingRange" })
        if #clients > 0 then
          return { "lsp", "treesitter" }
        end
        return { "treesitter", "indent" }
      end,
      fold_virt_text_handler = function(virt_text, lnum, end_lnum, width, truncate)
        local text = vim.fn.getline(lnum):gsub("^%s+", "")
        local suffix = " …  " .. (end_lnum - lnum)
        if vim.fn.strdisplaywidth(text) > width - 6 then
          text = truncate(text, width - 6)
        end
        return {
          { text, "NormalFloat" },
          { suffix, "Comment" },
        }
      end,
      open_fold_hl_timeout = 200,
      preview = {
        win_config = { border = "rounded", winblend = 12, maxheight = 15 },
      },
    },
  },
  { "kevinhwang91/promise-async", lazy = true },

  -- ====== 细胞自动机 ======
  { "Eandrju/cellular-automaton.nvim", cmd = "CellularAutomaton" },
}
