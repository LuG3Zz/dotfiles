-- 工具与集成：jieba / asynctasks / chezmoi 模板
-- （输入法自动切换见 lua/config/ime.lua：异步调用 fcitx5-remote）

return {

  -- ====== 中文分词（g: 变量必须在插件加载前设置）======
  -- 注意：release 分支不含预编译 .so，首次安装需本地编译（国内用 rsproxy 镜像）：
  --   cd ~/.local/share/nvim/lazy/jieba.vim
  --   PATH=<cargo 镜像 wrapper>:$PATH JIEBA_VIM_BUILD_FROM_SOURCE=1 \
  --     JIEBA_VIM_INSTALL_NVIM=1 bash build.sh
  -- 或直接 cargo --config 'source.crates-io.replace-with="rsproxy"' ...
  {
    "kkew3/jieba.vim",
    branch = "release",
    init = function()
      vim.g.jieba_vim_lazy = 1
      vim.g.jieba_vim_keymap = 1
    end,
    event = "VeryLazy",
  },

  -- ====== 异步任务（tasks.ini 在本配置目录）======
  {
    "skywind3000/asyncrun.vim",
    cmd = { "AsyncRun", "AsyncStop" },
  },
  {
    "skywind3000/asynctasks.vim",
    cmd = { "AsyncTask" },
    init = function()
      vim.g.asyncrun_open = 0 -- 不自动打开 quickfix
      vim.g.asynctasks_term_pos = "bottom"
      vim.g.asynctasks_term_rows = 12
      vim.g.asynctasks_term_reuse = 1
    end,
    keys = {
      { "<leader>X", "<cmd>AsyncTask file-run<cr>", desc = "Run file" },
      { "<leader>Cc", "<cmd>AsyncTask file-build<cr>", desc = "Compile current file" },
      { "<leader>Cb", "<cmd>AsyncTask cargo-build<cr>", desc = "Cargo build" },
      { "<leader>Ct", "<cmd>AsyncTask cargo-test<cr>", desc = "Cargo test" },
      { "<leader>Ck", "<cmd>AsyncTask cargo-check<cr>", desc = "Cargo check" },
      { "<leader>Cl", "<cmd>AsyncTask cargo-clippy<cr>", desc = "Cargo clippy" },
    },
  },

  -- ====== chezmoi 模板编辑（直接编辑源文件，写入时自动 apply）======
  -- blink 补全源：{{ }} 内的数据键/模板函数/块片段，仅 gotmpl 生效
  {
    "saghen/blink.cmp",
    optional = true,
    -- stylua: ignore
    opts = function(_, opts)
      opts.sources = opts.sources or {}
      opts.sources.per_filetype = opts.sources.per_filetype or {}
      opts.sources.per_filetype.gotmpl = vim.list_extend(
        vim.deepcopy(opts.sources.per_filetype.gotmpl or { "lsp", "path", "snippets", "buffer" }),
        { "chezmoi" }
      )
      opts.sources.providers = vim.tbl_extend("force", opts.sources.providers or {}, {
        chezmoi = { name = "chezmoi", module = "chezmoi-template.blink" },
      })
      return opts
    end,
  },
  {
    "dpezto/chezmoi-template.nvim",
    event = "VeryLazy",
    config = function()
      require("chezmoi-template").setup({
        apply = { force = true }, -- 跳过 chezmoi 对已修改目标的确认
        -- picker 自动探测，用 LazyVim 的 snacks.picker
      })
    end,
    keys = {
      { "<leader>cz", "<cmd>Chezmoi preview<cr>", desc = "Chezmoi preview" },
      { "<leader>cp", "<cmd>Chezmoi pick<cr>", desc = "Chezmoi pick (source files)" },
    },
  },

  -- ====== 文件浏览（oil，覆盖 LazyVim 默认 <leader>e）======
  {
    "stevearc/oil.nvim",
    keys = {
      {
        "<leader>e",
        function()
          require("oil").open_float()
          -- 浮窗渲染完成（oil 触发 OilEnter 事件）后自动打开预览，
          -- 替代原来 400ms 的定值延时
          vim.api.nvim_create_autocmd("User", {
            pattern = "OilEnter",
            once = true,
            callback = function(ev)
              if vim.bo[ev.data.buf].filetype == "oil" then
                require("oil").open_preview({})
              end
            end,
          })
        end,
        desc = "File explorer (oil, float + preview)",
      },
    },
    opts = {
      default_file_explorer = true,
      preview_win = {
        update_on_cursor_moved = true,
        preview_method = "fast_scratch",
        win_options = { winhl = "Normal:NormalFloat" },
      },
      float = {
        max_width = 0.6,
        max_height = 0.8,
        border = "rounded",
        preview_split = "auto",
      },
      keymaps = {
        ["q"] = "actions.close",
        ["<C-h>"] = false,
        ["<M-h>"] = "actions.select_split",
      },
    },
  },

  -- ====== 代码大纲 ======
  {
    "stevearc/aerial.nvim",
    keys = {
      { "<leader>O", "<cmd>AerialToggle!<cr>", desc = "Toggle outline" },
    },
    opts = {
      layout = { width = 35, default_direction = "prefer_right" },
      filter_kind = {
        "Class",
        "Constructor",
        "Enum",
        "Function",
        "Interface",
        "Method",
        "Struct",
        "Variable",
      },
      close_behavior = "auto",
      sources = { "lsp", "treesitter" },
    },
  },
}
