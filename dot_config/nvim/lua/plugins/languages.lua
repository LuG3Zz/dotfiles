-- 语言与文档：vimwiki / R.nvim / crates / minuet

return {
  -- ====== Vimwiki（懒加载：命令触发）======
  {
    "vimwiki/vimwiki",
    cmd = { "VimwikiIndex", "VimwikiMakeDiaryNote", "VimwikiTabIndex" },
    init = function()
      vim.g.vimwiki_global_ext = 0
      vim.g.vimwiki_list = {
        { path = "~/Documents/vimwiki", syntax = "markdown", ext = ".md", auto_diary_index = 1 },
      }
    end,
    keys = {
      { "<leader>W", "<cmd>VimwikiIndex<cr>", desc = "Vimwiki index" },
    },
  },

  -- ====== Markdown 渲染（buffer 内渲染标题/表格/代码块/列表等）======
  -- <leader>um 开关；vimwiki/rmd/qmd 同样生效。图标自动使用 mini.icons
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "vimwiki", "rmd", "qmd" },
    config = function(_, opts)
      require("render-markdown").setup(opts)
      Snacks.toggle({
        name = "Render Markdown",
        get = require("render-markdown").get,
        set = require("render-markdown").set,
      }):map("<leader>um")
    end,
    opts = {
      -- 沿用 LazyVim markdown extra 的调法：代码块块状背景+右侧留白，隐藏角标
      code = { sign = false, width = "block", right_pad = 1 },
      heading = { sign = false },
      -- vimwiki 自己管理复选框语法，交给它
      checkbox = { enabled = false },
    },
  },

  -- ====== R 语言（打开 R 文件前加载，保证 auto_start 正常触发）======
  {
    "R-nvim/R.nvim",
    event = { "BufReadPre", "BufNewFile" },
    pattern = { "*.R", "*.r", "*.Rmd", "*.rmd", "*.Rnw", "*.rnw", "*.qmd" },
    config = function()
      require("r").setup({
        R_args = { "--quiet", "--no-save" },
        auto_start = "always",
        min_editor_width = 72,
        rconsole_width = 78,
        hook = {
          on_filetype = function()
            vim.keymap.set("n", "<CR>", "<Plug>RDSendLine", { buffer = true })
            vim.keymap.set("v", "<CR>", "<Plug>RSendSelection", { buffer = true })
          end,
        },
        disable_cmds = {
          "RClearConsole",
          "RCustomStart",
          "RSPlot",
          "RSaveClose",
        },
      })
    end,
  },

  -- ====== Cargo 依赖管理（内置 LSP：blink 直接拿到版本补全/hover/code action）======
  {
    "saecki/crates.nvim",
    -- 仅在 Cargo.toml 加载（补全/hover/code action 只在这个文件里生效）
    event = { "BufRead Cargo.toml" },
    config = function()
      require("crates").setup({
        lsp = {
          enabled = true,
          actions = true,
          completion = true,
          hover = true,
        },
      })
    end,
    keys = {
      {
        "<leader>Cp",
        function() require("crates").show_popup() end,
        ft = { "rust", "toml" },
        desc = "Crates popup (versions/features/deps)",
      },
    },
  },

  -- ====== AI 补全（minuet + DeepSeek ghost text，<M-m> 开关）======
  -- 默认 auto_trigger_ft 为空、不主动补全，因此只由 <M-m> 触发加载
  {
    "milanglacier/minuet-ai.nvim",
    keys = {
      { "<M-m>", "<cmd>Minuet virtualtext toggle<cr>", desc = "Minuet: toggle ghost text" },
    },
    config = function()
      -- DeepSeek Key：优先环境变量，其次从 opencode auth.json 读取
      local key = os.getenv("DEEPSEEK_API_KEY")
      if not key then
        local f = io.open(vim.fn.expand("~/.local/share/opencode/auth.json"), "r")
        if f then
          local ok, data = pcall(vim.json.decode, f:read("*a"))
          f:close()
          if ok and data and data.deepseek and data.deepseek.key then
            key = data.deepseek.key
          end
        end
      end
      if not key then
        vim.notify("minuet: DeepSeek key not found in auth.json", vim.log.levels.WARN)
        return
      end
      vim.env.DEEPSEEK_API_KEY = key
      require("minuet").setup({
        provider = "openai_fim_compatible",
        provider_options = {
          openai_fim_compatible = {
            api_key = "DEEPSEEK_API_KEY",
            name = "deepseek",
            optional = { max_tokens = 512, top_p = 0.9 },
          },
        },
        virtualtext = {
          auto_trigger_ft = {}, -- 默认关闭，<M-m> 手动开启
          keymap = {
            accept = "<A-A>",
            accept_line = "<A-a>",
            accept_n_lines = "<A-z>",
            prev = "<A-[>",
            next = "<A-]>",
            dismiss = "<A-e>",
          },
        },
        add_single_line_entry = false,
        n_completions = 3,
        fetching_timeout = 2000,
      })
    end,
  },
}
