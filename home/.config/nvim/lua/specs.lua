local config = require("preset")
local icons = require("icons")
local augroup = vim.api.nvim_create_augroup("SpecsAugroup", { clear = true })

local jump = {
  src = "yorickpeterse/nvim-jump",
  config = function()
    require("jump").setup()
    vim.keymap.set({ "n", "x" }, "s", function()
      require("jump").start()
    end)
  end,
}
local surround = {
  src = "tpope/vim-surround",
  dependencies = { { src = "tpope/vim-repeat" } },
}
local abolish = { src = "tpope/vim-abolish" }
local mason = {
  src = "mason-org/mason.nvim",
  config = function()
    require("mason").setup()
    local registry = require("mason-registry")

    local ensure_installed = {
      "lua-language-server",
      "prettier",
      "prettierd",
      "tailwindcss-language-server",
      "vtsls",
      "phpactor",
      "php-cs-fixer",
      "blade-formatter",
      "stylua",
      "gopls",
      "rust-analyzer",
      "elm-language-server",
      "elm-format",
    }

    for _, tool in ipairs(ensure_installed) do
      local p = registry.get_package(tool)
      if not p:is_installed() then
        p:install()
      end
    end
  end,
}
local treesj = {
  src = "Wansmer/treesj",
  config = function()
    require("treesj").setup({ use_default_keymaps = false })
    vim.keymap.set("n", "<c-j>", "<cmd>TSJToggle<cr>", { silent = true, desc = "Join/split line" })
  end,
}
local treesitter = {
  src = "nvim-treesitter/nvim-treesitter",
  config = function()
    local ts = require("nvim-treesitter")
    local install_languages = {
      "haskell",
      "nix",
      "javascript",
      "typescript",
      "tsx",
      "lua",
      "html",
      "blade",
      "php",
      "diff",
      "go",
      "mermaid",
      "elm",
    }
    local activate_on_ft = vim.list_extend({
      "typescriptreact",
      "javascriptreact",
      "markdown",
      "opencode_output",
      "c",
    }, install_languages)

    local installed = ts.get_installed()
    local task = ts.install(install_languages)

    task:await(function(err)
      if err then
        vim.notify("Treesitter install failed: " .. err, vim.log.levels.ERROR)
      else
        local installed_after = ts.get_installed()
        if #installed ~= #installed_after then
          vim.notify("Treesitter parsers installed!", vim.log.levels.INFO)
        end
      end
    end)

    vim.api.nvim_create_autocmd("FileType", {
      group = augroup,
      pattern = activate_on_ft,
      callback = function()
        vim.treesitter.start()
        vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end,
    })
  end,
}
local lspconfig = {
  src = "neovim/nvim-lspconfig",
  config = function()
    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          runtime = {
            version = "LuaJIT",
          },
          workspace = {
            library = {
              vim.env.VIMRUNTIME,
            },
          },
        },
      },
    })
    vim.lsp.config("sourcekit", {
      cmd = { "xcrun", "sourcekit-lsp" },
      filetypes = { "swift" },
    })
    vim.lsp.config("phpactor", {
      init_options = {
        ["language_server.diagnostic_ignore_codes"] = {
          "worse.docblock_missing_return_type",
          "worse.docblock_missing_param",
          "worse.missing_return_type",
        },
      },
    })
    vim.lsp.config("vtsls", {
      settings = {
        typescript = {
          preferences = {
            importModuleSpecifier = "non-relative",
          },
        },
      },
    })
    vim.lsp.config("tailwindcss", {
      settings = {
        tailwindCSS = {
          lint = {
            suggestCanonicalClasses = "ignore",
          },
          classFunctions = { "tw", "clsx", "tw\\.[a-z-]+", "twMerge" },
        },
      },
    })

    vim.diagnostic.config({
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = icons.get("error"),
          [vim.diagnostic.severity.WARN] = icons.get("warn"),
          [vim.diagnostic.severity.INFO] = icons.get("info"),
          [vim.diagnostic.severity.HINT] = icons.get("hint"),
        },
      },
    })

    vim.diagnostic.handlers.loclist = {
      show = function(_, _, _, _)
        local items = vim.fn.getloclist(0, { items = 0 }).items
        vim.fn.setloclist(0, {}, "r", {
          items = items,
          quickfixtextfunc = function()
            local lines = {}
            for _, item in ipairs(vim.fn.getloclist(0, { items = 0 }).items) do
              local type = item.type
              local severity = type == "W" and " warning"
                or type == "I" and " info"
                or type == "N" and " note"
                or type == "E" and " error"
                or ""
              local range = tostring(item.lnum or 1)
              if item.end_lnum and item.lnum ~= item.end_lnum then
                range = range .. "-" .. item.end_lnum
              end
              if item.col and item.col > 0 then
                range = range .. " col " .. item.col
                if item.end_col and item.col ~= item.end_col then
                  range = range .. "-" .. item.end_col
                end
              end
              if item.nr and item.nr > 0 then
                severity = severity .. " " .. item.nr
              end
              table.insert(lines, "|" .. range .. severity .. "| " .. (item.text or ""))
            end
            return lines
          end,
        })
      end,
    }

    vim.lsp.document_color.enable(true, {}, { style = "virtual" })

    vim.lsp.enable({
      "sourcekit",
      "lua_ls",
      "phpactor",
      "tailwindcss",
      "vtsls",
      "cssls",
      "gopls",
      "rust_analyzer",
      "clangd",
      "elmls",
    })

    -- disable semantic highlight
    vim.api.nvim_create_autocmd("LspAttach", {
      group = augroup,
      callback = function(args)
        vim.keymap.set("n", "<leader>d", vim.diagnostic.setloclist, { buffer = args.buf })

        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.server_capabilities.semanticTokensProvider then
          client.server_capabilities.semanticTokensProvider = nil
        end
      end,
    })
  end,
}
local fff = {
  src = "dmtrKovalenko/fff.nvim",
  enabled = config.opts.file_picker ~= nil and config.opts.file_picker.provider == "fff",
  version = vim.version.range("0.10.*"),
  config = function()
    vim.api.nvim_create_autocmd("PackChanged", {
      group = augroup,
      callback = function(ev)
        local name, kind = ev.data.spec.name, ev.data.kind
        if name == "fff.nvim" and (kind == "install" or kind == "update") then
          if not ev.data.active then
            vim.cmd.packadd("fff.nvim")
          end
          require("fff.download").download_or_build_binary()
        end
      end,
    })

    local layout = {
      prompt_position = "top",
      flex = { wrap = "bottom" },
    }

    if config.opts.file_picker and config.opts.file_picker.preset == "corner" then
      layout = vim.tbl_extend("force", layout, {
        width = 0.4,
        height = 0.5,
        anchor = "bottom_left",
      })
    end

    if config.opts.file_picker and config.opts.file_picker.preset == "vertical" then
      layout = vim.tbl_extend("force", layout, {
        preview_position = "bottom",
      })
    end

    vim.g.fff = {
      prompt = " ",
      title = "Files",
      layout = layout,
      preview = { enabled = config.opts.file_picker and config.opts.file_picker.preset ~= "corner" },
      keymaps = {
        close = { "<esc>", "<c-c>" },
        cycle_grep_modes = "<c-_>",
        cycle_previous_query = "<c-k>",
      },
      icons = { enabled = false },
    }

    -- stylua: ignore start
    vim.keymap.set("n", "ff", function() require("fff").find_files() end)
    vim.keymap.set("n", "f,", function() require("fff").live_grep() end)
    vim.keymap.set("n", "f.", function() require("fff").resume() end)
    vim.keymap.set({ "n", "x" }, "fw", function() require('fff').live_grep_under_cursor() end)
    -- stylua: ignore end
  end,
}
local satellite = { src = "lewis6991/satellite.nvim" }
local illuminate = { src = "RRethy/vim-illuminate" }
local navic = {
  src = "SmiteshP/nvim-navic",
  config = function()
    require("nvim-navic").setup({
      lsp = {
        auto_attach = true,
      },
      highlight = true,
      click = true,
      icons = { enabled = config.opts.enable_icons },
      separator = " › ",
    })
  end,
}
local lualine = {
  src = "nvim-lualine/lualine.nvim",
  enabled = config.opts.statusline ~= nil,
  config = function()
    vim.o.showtabline = 0

    local conditions = {
      buffer_not_empty = function()
        return vim.fn.empty(vim.fn.expand("%:t")) ~= 1
      end,
      buffer_empty = function()
        return vim.fn.empty(vim.fn.expand("%:t")) == 1
      end,
      max_width = function(max_w)
        return function()
          return vim.o.columns <= max_w
        end
      end,
      screen_width = function(min_w)
        return function()
          return vim.o.columns > min_w
        end
      end,
      check_git_workspace = function()
        local filepath = vim.fn.expand("%:p:h")
        local gitdir = vim.fn.finddir(".git", filepath .. ";")
        return gitdir and #gitdir > 0 and #gitdir < #filepath
      end,
      diff_mode = function()
        return vim.o.diff == true
      end,
    }

    local branch = {
      "branch",
      icon = icons.get("branch"),
    }

    local filename = {
      "filename",
      path = 1,
      symbols = {
        modified = icons.get("modified"),
        readonly = icons.get("readonly"),
      },
      cond = function()
        return vim.bo.buftype ~= "terminal"
      end,
    }

    local term_filename = {
      function()
        local title = vim.b.term_title
        if title and title ~= "" and not title:match("^term://") then
          return "term: " .. (title:match("([^/]+)$") or title)
        end
        local name = vim.api.nvim_buf_get_name(0)
        local cmd = name:match(":([^:]+)$") or name
        return "term: " .. (cmd:match("([^/]+)$") or cmd)
      end,
      cond = function()
        return vim.bo.buftype == "terminal"
      end,
    }

    local winbar_filename = {
      "filename",
      path = 0,
      shorting_target = vim.fn.winwidth(0) / 2,
      symbols = {
        modified = icons.get("modified"),
        readonly = icons.get("readonly"),
        -- unnamed = " ",
      },
      -- cond = conditions.buffer_not_empty,
    }

    local navic_status = {
      function()
        return require("nvim-navic").get_location()
      end,
      cond = function()
        return require("nvim-navic").is_available() and conditions.screen_width(120)()
      end,
    }

    local lsp = {
      "lsp_status",
      cond = conditions.screen_width(120),
    }

    local diff = {
      "diff",
      cond = conditions.screen_width(120),
    }

    local diagnostics = {
      "diagnostics",
      sources = { "nvim_diagnostic" },
      symbols = icons.diagnostics_symbols(),
      cond = conditions.screen_width(120),
    }

    local cwd = {
      function()
        local dir = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
        if config.opts.statusline.preset == "flat" then
          dir = "[" .. dir .. "]"
        end
        return dir
      end,
      cond = function()
        return config.opts.statusline.preset ~= "flat"
      end,
    }

    local macro = {
      function()
        local char_register = vim.fn.reg_recording()
        if #char_register > 0 then
          return "REC @" .. char_register
        end
        return ""
      end,
    }

    local quickfix_title = {
      function()
        return vim.w.quickfix_title
      end,
      cond = function()
        return vim.w.quickfix_title ~= nil
      end,
    }

    local selectioncount = {
      "selectioncount",
    }

    local location = {
      "location",
    }

    local progress = {
      "progress",
    }

    local tabs = {
      "tabs",
      use_mode_colors = config.opts.statusline ~= nil,
      tabs_color = (config.opts.statusline == nil or config.opts.statusline.preset == "flat") and {
        active = "Cursor",
        inactive = "StatusLine",
      } or {
        active = "lualine_a_normal",
        inactive = "lualine_a_inactive",
      },
      show_modified_status = false,
      cond = function()
        local tabcount = #vim.api.nvim_list_tabpages()
        return tabcount > 1
      end,
    }

    local orgmode_status = {
      function()
        ---@diagnostic disable-next-line: undefined-field
        return _G.orgmode.statusline()
      end,
      cond = conditions.screen_width(120),
    }

    local preset = config.opts.statusline and config.opts.statusline.preset
    local scope = (config.opts.statusline and config.opts.statusline.scope) or "global"
    local is_global = scope ~= "window"

    -- default separators
    local section_seps = { left = "", right = "" }
    local component_seps = { left = "", right = "" }

    if preset == "bubble" or preset == "bubble2" then
      section_seps = { left = icons.sep("round_right_filled"), right = icons.sep("round_left_filled") }
    elseif preset == "slanted" then
      section_seps = { left = icons.sep("slant_right_filled"), right = icons.sep("slant_left_filled") }
    elseif preset == "slanted2" then
      section_seps = { left = icons.sep("slant_right_upper"), right = icons.sep("slant_left_upper") }
    elseif preset == "slanted3" then
      section_seps = { left = icons.sep("slant_right_upper"), right = icons.sep("slant_left_filled") }
    elseif preset == "asymmetric" then
      section_seps = { left = icons.sep("slant_right_upper"), right = icons.sep("round_left_filled") }
    elseif preset == "asymmetric2" then
      section_seps = { left = icons.sep("round_right_filled"), right = icons.sep("slant_left_upper") }
    end

    ---@param component table
    ---@param side? "left"|"right"|"both"
    local function edge_component(component, side)
      side = side or "both"
      if section_seps.left == "" and section_seps.right == "" then
        return component
      end
      return vim.tbl_extend("force", component, {
        separator = {
          left = side ~= "right" and " " .. section_seps.right or "",
          right = side ~= "left" and section_seps.left .. " " or "",
        },
      })
    end

    local disabled_winbar_filetypes = {}
    if config.opts.winbar and config.opts.winbar.provider == "lualine" then
      disabled_winbar_filetypes = { "opencode_output", "opencode", "terminal", "help" }
    end

    local active_sections
    local inactive_sections = nil
    local global_sections = {
      lualine_a = {
        edge_component(cwd, preset == "bubble" and "both" or "right"),
        tabs,
      },
      lualine_b = {
        quickfix_title,
        filename,
        term_filename,
      },
      lualine_c = config.opts.breadcrumbs and config.opts.breadcrumbs.placement == "statusline" and {
        navic_status,
      } or {},
      lualine_x = {
        orgmode_status,
        lsp,
        diagnostics,
      },
      lualine_y = {
        diff,
        branch,
      },
      lualine_z = {
        selectioncount,
        macro,
        location,
        edge_component(progress, preset == "bubble" and "both" or "left"),
      },
    }
    local window_sections = {
      lualine_a = {
        tabs,
      },
      lualine_b = {
        filename,
        term_filename,
        quickfix_title,
      },
      lualine_c = {},
      lualine_x = {
        diagnostics,
      },
      lualine_y = {},
      lualine_z = {
        location,
        edge_component(progress, preset == "bubble" and "both" or "left"),
      },
    }
    local window_inactive_sections = {
      lualine_a = {},
      lualine_b = {},
      lualine_c = { filename, term_filename },
      lualine_x = {},
      lualine_y = {},
      lualine_z = {},
    }
    if is_global then
      active_sections = global_sections
    else
      active_sections = window_sections
      inactive_sections = window_inactive_sections
    end

    local lualine_config = {
      options = {
        globalstatus = is_global,
        always_divide_middle = false,
        always_show_tabline = false,
        component_separators = component_seps,
        section_separators = section_seps,
        disabled_filetypes = { winbar = disabled_winbar_filetypes },
        theme = preset == "flat" and {
          normal = {
            a = "StatusLine",
            b = "StatusLine",
            c = "StatusLine",
          },
          inactive = {
            a = "StatusLineNC",
            b = "StatusLineNC",
            c = "StatusLineNC",
          },
        } or "auto",
      },
      sections = active_sections,
      inactive_sections = inactive_sections,
    }
    if config.opts.winbar and config.opts.winbar.provider == "lualine" then
      lualine_config.winbar = {
        lualine_b = { edge_component(winbar_filename, preset == "bubble" and "both" or "left") },
        lualine_c = config.opts.breadcrumbs and config.opts.breadcrumbs.placement == "winbar" and { navic_status }
          or {},
      }
      lualine_config.inactive_winbar = {
        lualine_b = { edge_component(winbar_filename, preset == "bubble" and "both" or "left") },
        lualine_c = {},
      }
    end
    require("lualine").setup(lualine_config)
  end,
}

local incline = {
  src = "b0o/incline.nvim",
  enabled = config.opts.winbar ~= nil and config.opts.winbar.provider == "incline",
  config = function()
    if config.opts.winbar and config.opts.winbar.provider ~= "incline" then
      return
    end

    local preset = config.opts.winbar and config.opts.winbar.preset
    local wrap_char = ({
      bubble = {
        left = icons.sep("round_left_filled"),
        right = icons.sep("round_right_filled"),
      },
      bubble2 = {
        left = icons.sep("round_left_filled"),
        right = "",
      },
      slanted = {
        left = icons.sep("slant_left_filled"),
        right = icons.sep("slant_right_filled"),
      },
      slanted2 = {
        left = icons.sep("slant_left_upper"),
        right = icons.sep("slant_right_upper"),
      },
      slanted3 = {
        left = icons.sep("slant_left_filled"),
        right = icons.sep("slant_right_upper"),
      },
      asymmetric = {
        left = icons.sep("round_left_filled"),
        right = icons.sep("slant_right_upper"),
      },
      asymmetric2 = {
        left = icons.sep("slant_left_upper"),
        right = icons.sep("round_right_filled"),
      },
    })[preset]

    if wrap_char == nil or preset == "simple" then
      wrap_char = { left = "", right = "" }
    end

    require("incline").setup({
      window = {
        padding = 0,
        margin = { vertical = 0 },
        overlap = { borders = true },
      },
      ignore = { filetypes = { "curl" } },
      highlight = {
        groups = {
          InclineNormal = "StatusLine",
          InclineNormalNC = "StatusLineNC",
        },
      },
      render = function(props)
        local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")

        if filename == "" then
          filename = "[No Name]"
        end

        local modified = vim.bo[props.buf].modified
        local modified_char = nil

        if modified then
          modified_char = icons.get("modified")
        end

        if not preset or preset == "flat" then
          return { { modified_char }, { " " .. filename .. " " } }
        end

        return {
          { wrap_char.left },
          { modified_char, gui = "reverse" },
          { " " .. filename .. " ", gui = "reverse" },
          { wrap_char.right },
        }
      end,
    })
  end,
}

local outline = {
  src = "hedyhli/outline.nvim",
  config = function()
    require("outline").setup({
      outline_window = {
        width = 40,
        relative_width = false,
        auto_close = true,
      },
    })
    vim.keymap.set("n", "<leader>s", "<cmd>Outline<CR>", { silent = true, desc = "Toggle Outline" })
  end,
}
local fugitive = {
  src = "tpope/vim-fugitive",
  config = function()
    vim.cmd([[
      cabbrev <expr> git getcmdtype() == ':' && getcmdline() =~# '^git' ? 'Git' : 'git'
    ]])

    local fugitive_prefix = "<c-g>"
    local fugitive_map = function(key)
      return fugitive_prefix .. key
    end

    vim.api.nvim_create_autocmd("FileType", {
      group = augroup,
      pattern = { "git", "fugitive", "fugitiveblame" },
      callback = function(ev)
        for _, key in ipairs({ "q", "gq", "x", "<c-c>" }) do
          vim.keymap.set("n", key, "<cmd>bd<cr>", { buffer = true })
        end
        vim.keymap.set("n", "<c-n>", ")", { remap = true, buffer = true })
        vim.keymap.set("n", "<c-p>", "(", { remap = true, buffer = true })
        vim.keymap.set("n", "o", "gO", {
          buffer = true,
          remap = true,
          silent = true,
          desc = "vert split",
        })

        if ev.match == "git" then
          vim.wo.foldmethod = "syntax"
          vim.wo.foldlevel = 0
        end

        if ev.match == "fugitive" then
          vim.keymap.set("n", "<tab>", "=", { remap = true, buffer = true })
        end

        local winid = vim.api.nvim_get_current_win()
        vim.wo[winid][0].number = false
        vim.wo[winid][0].cursorline = true
        vim.wo[winid][0].cursorlineopt = "both"
      end,
    })

    local last_pos = { 1, 0 }
    vim.keymap.set("n", fugitive_map("s"), function()
      local wins = vim.api.nvim_tabpage_list_wins(0)
      for _, win in ipairs(wins) do
        local bufnr = vim.api.nvim_win_get_buf(win)
        local ft = vim.bo[bufnr].filetype
        if ft == "fugitive" then
          last_pos = vim.api.nvim_win_get_cursor(win)
          vim.api.nvim_win_close(win, true)
          return
        end
      end
      vim.cmd("Git")
      vim.api.nvim_win_set_cursor(vim.api.nvim_tabpage_get_win(0), last_pos)
    end, { silent = true })
    vim.keymap.set("n", "<leader>gg", "<cmd>tab Git<cr>", { silent = true })
    vim.keymap.set("n", fugitive_map("g"), "<cmd>tab Git<cr>", { silent = true })
    vim.keymap.set("n", fugitive_map("v"), "<cmd>vert Git<cr>", { silent = true })

    -- fugitive log
    local log_count = 500
    local log_format = '--pretty=format:"%h │ %<(10,trunc)%an %>(12,trunc)%ar │ %s %d"'
    local log_str = "log " .. log_format .. " --no-merges --max-count=" .. log_count
    vim.keymap.set("n", fugitive_map("f"), "<cmd>tab Git log " .. log_format .. " -- %<cr>", { silent = true })
    vim.keymap.set("n", fugitive_map("l"), "<cmd>tab Git " .. log_str .. "<cr>", { silent = true })
    vim.keymap.set("n", fugitive_map("n"), function()
      local prev_pos = vim.fn.getpos(".")
      vim.cmd("normal! G0")
      local hash = vim.fn.expand("<cword>")
      vim.fn.setpos(".", prev_pos)
      if vim.fn.line("$") == log_count then
        vim.cmd("tab Git " .. log_str .. " " .. hash .. "^")
      end
    end, { silent = true, desc = "paginate fugitive log" })
  end,
}

---@param msg string
---@param cmd_template string
---@return fun()
local function prompt_cmd(msg, cmd_template)
  return function()
    local ok, value = pcall(vim.fn.input, msg)
    if ok and value ~= "" then
      vim.cmd(cmd_template:gsub("%$", function()
        return value
      end))
    end
  end
end

local diffview = {
  src = "dlyongemallo/diffview-plus.nvim",
  config = function()
    vim.o.fillchars = "diff: "

    require("diffview").setup({
      default_args = {
        DiffviewOpen = { "--imply-local" },
      },
      use_icons = icons.enabled,
      file_panel = {
        listing_style = "list",
        show_branch_name = true,
      },
      view = {
        merge_tool = {
          layout = "diff3_mixed",
        },
      },
    })
    vim.keymap.set("n", "<leader>gs", "<cmd>DiffviewOpen<cr>", { silent = true })
    vim.keymap.set("n", "<leader>gl", "<cmd>DiffviewFileHistory<cr>", { silent = true })
    vim.keymap.set("n", "<leader>gf", "<cmd>DiffviewFileHistory %<cr>", { silent = true })
    vim.keymap.set("n", "<leader>gy", "<cmd>DiffviewFileHistory -g --range=stash<cr>", { silent = true })
    vim.keymap.set("n", "<leader>gd", prompt_cmd("Diff branch: ", "DiffviewOpen $...HEAD"), { silent = true })
    vim.keymap.set("n", "<leader>gv", prompt_cmd("Show git commit: ", "DiffviewOpen $^..$"), { silent = true })
    vim.keymap.set("n", "<leader>g,", prompt_cmd("Search git: ", 'DiffviewFileHistory -S"$"'), { silent = true })
    vim.keymap.set(
      "n",
      "<leader>gc",
      prompt_cmd("Search commit message: ", 'DiffviewFileHistory --grep="$"'),
      { silent = true }
    )
  end,
}
local oil = {
  src = "https://forge.barrettruth.com/barrettruth/canola.nvim",
  config = function()
    require("oil").setup({
      columns = {
        "size",
      },
      view_options = { show_hidden = true },
      keymaps = {
        ["<localleader>tt"] = { "actions.open_terminal", mode = "n" },
        ["l"] = { "actions.select", mode = "n" },
        ["h"] = { "actions.parent", mode = "n" },
      },
    })
    vim.keymap.set("n", "<leader>e", "<cmd>Oil<cr>", { silent = true })
  end,
}
local gitsigns = {
  src = "lewis6991/gitsigns.nvim",
  config = function()
    local gs = require("gitsigns")
    gs.setup({
      on_attach = function(buffer)
        local function map(mode, l, r, desc)
          vim.keymap.set(mode, l, r, { buffer = buffer, desc = desc })
        end

        -- stylua: ignore start
        map("n", "]g", function() gs.nav_hunk("next", { target = "all" }) end, "Next Hunk")
        map("n", "[g", function() gs.nav_hunk("prev", { target = "all" }) end, "Prev Hunk")
        map({ "n", "v" }, "<leader>ghs", gs.stage_hunk, "Toggle Stage Hunk")
        map({ "n", "v" }, "<leader>ghr", gs.reset_hunk, "Reset Hunk")
        map("n", "<leader>ghq", gs.setqflist, "Add hunks to qflist")
        map("n", "<leader>ghS", gs.stage_buffer, "Stage Buffer")
        map("n", "<leader>ghX", gs.reset_buffer_index, "Unstage Buffer")
        map("n", "<leader>ghR", gs.reset_buffer, "Reset Buffer")
        map("n", "<leader>ghp", gs.preview_hunk, "Preview Hunk")
        map("n", "<leader>ghP", gs.preview_hunk_inline, "Preview Hunk Inline")
        map("n", "<leader>ghb", function() gs.blame_line({ full = true }) end, "Blame Line")
        map("n", "<leader>ghd", gs.diffthis, "Diff This")
        map("n", "<leader>ghD", function() gs.diffthis("~") end, "Diff This ~")
        map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "GitSigns Select Hunk")
        map({ "n" }, "<leader>gb", gs.blame, "Blame")
        -- stylua: ignore end
      end,
      current_line_blame = true,
      current_line_blame_opts = { delay = 400 },
    })
  end,
}
local grug_far = {
  src = "MagicDuck/grug-far.nvim",
  config = function()
    local gf = require("grug-far")
    gf.setup({
      icons = { enabled = false },
      transient = true,
      windowCreationCommand = "tab split",
      resultsSeparatorLineChar = "-",
      engines = {
        ripgrep = {
          extraArgs = "--smart-case --hidden --glob=!.git",
        },
      },
      openTargetWindow = {
        preferredLocation = vim.o.splitright and "right" or "left",
      },
    })
    vim.keymap.set("n", "<leader><c-f>", "<cmd>GrugFar<cr>", { silent = true })
    vim.keymap.set("x", "<leader><c-f>", gf.with_visual_selection, { silent = true })
  end,
}
local zen = {
  src = "folke/zen-mode.nvim",
  config = function()
    local zen = require("zen-mode")
    local width = math.max(vim.o.columns * 0.4, 80)
    zen.setup({
      window = {
        width = width,
        options = {
          number = false,
        },
      },
      on_open = function()
        local ok, inc = pcall(require, "incline")
        if not ok then
          return
        end
        inc.toggle()
      end,
      on_close = function()
        local ok, inc = pcall(require, "incline")
        if not ok then
          return
        end
        inc.toggle()
      end,
    })
    vim.keymap.set("n", "<leader>z", function()
      require("zen-mode").toggle()
    end, { desc = "Toggle zen mode" })
  end,
}
local blink_cmp = {
  src = "saghen/blink.cmp",
  version = vim.version.range("1.*"),
  config = function()
    require("blink.cmp").setup({
      signature = {
        enabled = true,
        window = { show_documentation = true },
      },
      completion = {
        accept = {
          auto_brackets = {
            enabled = false,
          },
        },
        menu = { draw = { columns = { { "label", "label_description", gap = 1 }, { "kind" } } } },
        documentation = { auto_show = true },
      },
      keymap = {
        -- same as ctrl+/
        ["<C-_>"] = { "show" },
      },
      cmdline = {
        enabled = config.opts.enable_cmdline_completion == true,
        completion = {
          menu = { auto_show = true },
          list = { selection = { preselect = false } },
        },
      },
      sources = {
        per_filetype = {
          org = { "orgmode", "snippets" },
          sql = { "dadbod", "snippets" },
        },
        providers = {
          dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink" },
          orgmode = { name = "Orgmode", module = "orgmode.org.autocompletion.blink", fallbacks = { "buffer" } },
        },
      },
    })
  end,
}
local blink_indent = {
  src = "saghen/blink.indent",
  config = function()
    require("blink.indent").setup({
      static = {
        char = "┊",
      },
      scope = {
        char = "│",
        highlights = {
          "BlinkIndentScope",
        },
      },
    })
  end,
}
local sidescroll = {
  src = "pirey/vim-sidescroll",
}
local winpick = {
  src = "pirey/winpick.nvim",
  config = function()
    require("winpick").setup({
      border = "none",
      padding = { x = 3, y = 1 },
    })
    vim.keymap.set("n", "<c-w>p", require("winpick").pick, { desc = "Pick window" })
    vim.keymap.set("n", "<c-w><c-p>", require("winpick").pick, { desc = "Pick window" })
  end,
}
local scratch = {
  src = "pirey/scratch.nvim",
  config = function()
    require("scratch").setup()
    vim.keymap.set("n", "<localleader>s", "<cmd>tab Scratch<cr>", { silent = true })
  end,
}
local conform = {
  src = "stevearc/conform.nvim",
  dependencies = { { src = "mason-org/mason.nvim" } },
  config = function()
    require("conform").setup({
      formatters_by_ft = {
        swift = { "swiftformat" },
        go = { "gofmt" },
        rust = { "rustfmt" },
        lua = { "stylua" },
        php = { "php_cs_fixer" },
        blade = { "blade-formatter" },
        elm = { "elm_format" },
        markdown = { "prettierd", "prettier", stop_after_first = true },
        json = { "prettierd", "prettier", stop_after_first = true },
        javascript = { "prettierd", "prettier", stop_after_first = true },
        javascriptreact = { "prettierd", "prettier", stop_after_first = true },
        typescript = { "prettierd", "prettier", stop_after_first = true },
        typescriptreact = { "prettierd", "prettier", stop_after_first = true },
        css = { "prettierd", "prettier", stop_after_first = true },
        haskell = { "fourmolu" },
      },
    })
    vim.keymap.set("n", "<leader>F", function()
      require("conform").format({ async = true })
    end)
  end,
}
local orgmode = {
  src = "nvim-orgmode/orgmode",
  config = function()
    require("orgmode").setup({
      mappings = { org = { org_toggle_checkbox = "<leader>o<tab>" } },
      win_split_mode = "tabnew",
      org_default_notes_file = "~/org/inbox.org",
      org_todo_keywords = { "TODO", "STARTED", "|", "DONE", "INVALID" },
      org_log_done = false,
      org_agenda_span = "day",
      org_agenda_files = { "~/org/**/*.org", "~/vault-org/**/*.org" },
      org_agenda_time_grid = {
        times = { 200, 400, 600, 800, 1000, 1200, 1400, 1600, 1800, 2000, 2200, 2400 },
      },
      org_agenda_custom_commands = {
        l = {
          description = "All Items",
          types = {
            {
              type = "tags",
              org_agenda_overriding_header = "All Items",
            },
          },
        },
        p = {
          description = "Projects Agenda",
          types = {
            {
              type = "agenda",
              org_agenda_overriding_header = "Projects Agenda",
              org_agenda_files = { "~/vault-org/projects/**/*.org" },
            },
            {
              type = "tags_todo",
              org_agenda_overriding_header = "Project TODO",
              org_agenda_files = { "~/vault-org/projects/**/*.org" },
            },
          },
        },
        d = {
          description = "Projects DONE",
          types = {
            {
              type = "tags",
              match = 'TODO="DONE"',
              org_agenda_overriding_header = "Project DONE",
              org_agenda_files = { "~/vault-org/projects/**/*.org" },
            },
          },
        },
      },
    })
    vim.api.nvim_create_autocmd("FileType", {
      group = augroup,
      pattern = "orgagenda",
      callback = function()
        vim.cmd("setl cursorline")
      end,
    })
  end,
}
local markdown = {
  src = "MeanderingProgrammer/render-markdown.nvim",
  config = function()
    require("render-markdown").setup({
      anti_conceal = { enabled = false },
      file_types = { "markdown", "opencode_output" },
      heading = { enabled = false },
      bullet = { enabled = false },
    })
  end,
}
local opencode = {
  src = "sudo-tee/opencode.nvim",
  dependencies = {
    { src = "saghen/blink.cmp", version = vim.version.range("1.*") },
    { src = "MeanderingProgrammer/render-markdown.nvim" },
  },
  config = function()
    require("opencode").setup({
      preferred_picker = "select",
      keymap_prefix = "<leader>a",
      keymap = {
        output_window = {
          ["<esc>"] = false,
        },
        input_window = {
          ["<cr>"] = { "submit_input_prompt", mode = { "n", "i" } },
          ["<esc>"] = false,
        },
      },
      ui = {
        window_width = 0.5,
        icons = { preset = config.opts.enable_icons and "nerdfonts" or "text" },
      },
    })
    vim.keymap.set("n", "<localleader>a", "<cmd>Opencode<cr>")
  end,
}
local curl = {
  src = "pirey/curl.nvim",
  config = function()
    require("curl").setup()
    vim.keymap.set("n", "<localleader>c", "<cmd>CurlOpen<cr>")
    vim.cmd([[
      cabbrev <expr> cu getcmdtype() == ':' && getcmdline() =~# '^cu' ? 'CurlOpen' : 'cu'
    ]])
  end,
}
local dadbod_ui = {
  src = "kristijanhusak/vim-dadbod-ui",
  dependencies = {
    { src = "tpope/vim-dadbod" },
    { src = "kristijanhusak/vim-dadbod-completion" },
  },
  config = function()
    vim.g.db_ui_execute_on_save = 0
    local function open_dbui()
      local current_tab = vim.api.nvim_get_current_tabpage()
      local already_in_dbui_tab = false
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(current_tab)) do
        local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
        if ft == "dbout" then
          already_in_dbui_tab = true
          break
        end
      end
      if already_in_dbui_tab then
        vim.cmd("DBUI")
        return
      end
      for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
          local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
          if ft == "dbui" or ft == "dbout" then
            vim.api.nvim_set_current_tabpage(tab)
            vim.api.nvim_set_current_win(win)
            return
          end
        end
      end
      vim.cmd("tab DBUI")
    end
    vim.keymap.set("n", "<localleader>d", open_dbui)
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "sql", "mysql", "plsql" },
      callback = function()
        vim.keymap.set("n", "<cr>", "<Plug>(DBUI_ExecuteQuery)<Cmd>write<CR>", { silent = true, buffer = true })
      end,
    })
  end,
}

---@class Spec
---@field src string
---@field enabled? boolean
---@field config? fun()
---@field dependencies? Spec[]
---@field version? string

---@param specs_ext Spec[]
local function setup(specs_ext)
  local specs = {}
  local configs = {}

  local function normalize_src(src)
    if src:match("^[a-z]+://") then
      return src
    end
    return "https://github.com/" .. src:gsub("^/", "")
  end

  -- resolve specs and configs
  for _, spec in ipairs(specs_ext) do
    if spec.enabled == false then
      goto continue
    end
    if spec.dependencies then
      for _, dep in ipairs(spec.dependencies) do
        if dep.enabled == false then
          goto continue_dep
        end
        table.insert(specs, { src = normalize_src(dep.src), version = dep.version })
        if dep.config then
          table.insert(configs, dep.config)
        end
        ::continue_dep::
      end
    end
    table.insert(specs, vim.tbl_extend("force", spec, { src = normalize_src(spec.src) }))
    if spec.config then
      table.insert(configs, spec.config)
    end
    ::continue::
  end

  -- install packages
  vim.pack.add(specs, { confirm = false })

  -- configure packages
  for _, config_fn in ipairs(configs) do
    if type(config_fn) == "function" then
      config_fn()
    end
  end
end

setup({
  require("themes.onedark"),
  require("themes.nightfox"),
  require("themes.iceberg"),
  require("themes.tokyonight"),
  require("themes.poimandres"),

  -- EDITING
  jump,
  surround,
  abolish,
  treesj,
  conform,
  blink_cmp,
  blink_indent,
  sidescroll,
  winpick,
  scratch,

  -- UI
  fff,
  satellite,
  illuminate,
  navic,
  lualine,
  incline,
  outline,
  fugitive,
  diffview,
  oil,
  gitsigns,
  grug_far,
  zen,

  -- TOOLS
  mason,
  treesitter,
  lspconfig,

  orgmode,
  markdown,
  opencode,
  curl,
  dadbod_ui,
})
