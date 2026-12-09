return {
  src = "navarasu/onedark.nvim",
  config = function()
    local highlights = {
      -- NOTE: MY PERSONAL PATCH FOR ONEDARK THEME
      -- REDUCE RED, YELLOW AND ORANGE TO MAKE IT MORE BLUE-ISH

      ["CursorLineNr"] = { fmt = "bold" },
      ["QuickFixLine"] = { bg = "$bg1" },

      ["Special"] = { fg = "$cyan" },
      ["@constant"] = { fg = "$fg", fmt = "italic" },
      ["@constant.macro"] = { fg = "$fg", fmt = "italic" },
      ["@constructor"] = { fg = "$fg" },
      ["@module"] = { fg = "$cyan" },
      ["@tag"] = { fg = "$cyan" },
      ["@tag.attribute"] = { fg = "$blue", fmt = "italic" },
      ["@tag.delimiter"] = { fg = "$fg" },
      ["Type"] = { fg = "$cyan" },
      ["@type"] = { fg = "$cyan" },
      ["@variable.builtin"] = { fg = "$cyan" },
      ["@variable.parameter"] = { fg = "$fg" },
      ["@type.builtin"] = { fg = "$blue" },
      -- ["@markup.heading"] = { fg = "$fg" },
      ["@markup.heading.1"] = { fg = "$cyan", fmt = "bold" },
      ["@markup.heading.3"] = { fg = "$blue", fmt = "bold" },
      ["@org.checkbox"] = { link = "Comment" },
      ["@org.checkbox.checked"] = { link = "String" },
      ["@org.keyword.done"] = { fg = "#98c379", fmt = "bold" },

      -- float
      ["Pmenu"] = { bg = "$bg0", fg = "$fg" },
      ["NormalFloat"] = { bg = "$bg0", fg = "$fg" },

      -- float border
      ["FloatBorder"] = { bg = "$bg0", fg = "$bg3" },
      ["BlinkCmpDocSeparator"] = { bg = "$bg0", fg = "$bg3" },
      ["BlinkCmpDocBorder"] = { bg = "$bg0", fg = "$bg3" },
      ["BlinkCmpMenuBorder"] = { bg = "$bg0", fg = "$bg3" },
      ["BlinkCmpSignatureHelpBorder"] = { bg = "$bg0", fg = "$bg3" },
      ["PmenuBorder"] = { bg = "$bg0", fg = "$bg3" },

      -- mini.nvim
      ["MiniPickBorder"] = { bg = "$bg0", fg = "$bg3" },
      ["MiniPickBorderBusy"] = { bg = "$bg0", fg = "$bg3" },
      ["MiniPickBorderText"] = { fmt = "none" },
      ["MiniPickNormal"] = { bg = "$bg0" },
      ["MiniFilesNormal"] = { bg = "$bg0" },
      ["MiniFilesBorder"] = { bg = "$bg0", fg = "$bg3" },

      ["FzfLuaBufFlagCur"] = { link = "Title" },
      ["FzfLuaHeaderText"] = { link = "Title" },
      ["FzfLuaPathLineNr"] = { link = "Title" },
      ["FzfLuaHeaderBind"] = { link = "Title" },
      ["FzfLuaTabMarker"] = { link = "Title" },
      ["FzfLuaBorder"] = { fg = "$bg3" },
      ["FzfLuaFzfBorder"] = { fg = "$bg3" },
      ["FzfLuaFzfSeparator"] = { fg = "#444444" },

      ["FoldColumn"] = { link = "Comment" },

      -- colorfix
      ["@spell"] = {},
      ["@nospell"] = {},
      ["@org.agenda.scheduled"] = { fg = "$green" },

      ["BlinkIndent"] = { fg = "#383c44" },
      ["BlinkIndentScope"] = { fg = "#454a56" },
    }

    -- setup() merges attributes; clear omitted ones to preserve the overrides.
    for _, highlight in pairs(highlights) do
      if not highlight.link then
        for _, attribute in ipairs({ "fg", "bg", "sp", "fmt" }) do
          highlight[attribute] = highlight[attribute] or "none"
        end
      end
    end

    require("onedark").setup({
      colors = {
        bg0 = "#21252b", -- Match Ghostty's Atom One Dark background.
      },
      highlights = highlights,
    })

    local onedark_group = vim.api.nvim_create_augroup("CustomOnedark", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = onedark_group,
      pattern = "onedark",
      callback = function()
        local c = require("onedark.colors")

        vim.api.nvim_create_autocmd("FileType", {
          group = onedark_group,
          pattern = "qf",
          callback = function()
            local winnr = vim.api.nvim_get_current_win()
            local ns_id = vim.api.nvim_create_namespace("qf_hl")

            vim.wo[winnr].cursorlineopt = "both"

            vim.api.nvim_win_set_hl_ns(winnr, ns_id)
            vim.api.nvim_set_hl(ns_id, "CursorLine", { bg = c.bg1 })
          end,
        })
      end,
    })
  end
}
