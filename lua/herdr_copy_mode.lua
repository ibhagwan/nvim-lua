-- Copy-mode settings for Herdr's `edit_scrollback` overlay.
--
-- `edit_scrollback` writes /tmp/herdr-scrollback-<pid>-<nanos>-<attempt>.txt
-- and launches `$EDITOR` (nvim --noplugin here) in a zoomed overlay pane.
-- Keep this scoped to those temp files so the rest of the Neovim config is
-- untouched.

local function configure(buf, win)
  local bo = vim.bo[buf]
  bo.modifiable = false
  bo.readonly = true
  bo.swapfile = false
  bo.undofile = false
  bo.bufhidden = "wipe"

  local wo = vim.wo[win]
  wo.number = true
  wo.relativenumber = true
  wo.cursorline = false
  wo.cursorcolumn = false
  wo.signcolumn = "no"
  wo.foldcolumn = "0"
  wo.foldenable = false
  wo.wrap = true
  wo.linebreak = false
  wo.breakindent = false
  wo.list = false
  wo.colorcolumn = ""
  wo.scrolloff = 0
  wo.sidescrolloff = 0
  wo.spell = false
  wo.statusline = " COPY MODE  %l:%-3c  %L lines  |  q/Esc quit  v/V select  y yank"

  -- Copy to the outer terminal through Herdr's OSC 52 handling. Pasting is not
  -- part of copy mode; returning {} avoids blocking on a terminal reply.
  local osc52 = require("vim.ui.clipboard.osc52")
  local function copy_provider(reg)
    local copy = osc52.copy(reg)
    return function(lines)
      if #vim.api.nvim_list_uis() > 0 then
        copy(lines)
      end
    end
  end
  vim.g.clipboard = {
    name = "herdr-osc52",
    copy = { ["+"] = copy_provider("+"), ["*"] = copy_provider("*") },
    paste = { ["+"] = function() return {} end, ["*"] = function() return {} end },
  }
  vim.o.clipboard = "unnamedplus"

  vim.o.laststatus = 2
  vim.o.cmdheight = 1
  vim.o.hlsearch = true
  vim.o.incsearch = true
  vim.o.showmode = false

  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, {
      buffer = buf,
      silent = true,
      nowait = true,
      desc = desc,
    })
  end
  map("n", "q", "<Cmd>qa!<CR>", "Leave copy mode")
  map("n", "<Esc>", "<Cmd>qa!<CR>", "Leave copy mode")
  map("x", "q", "<Cmd>qa!<CR>", "Leave copy mode")

  vim.schedule(function()
    if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
      local last = vim.api.nvim_buf_line_count(buf)
      pcall(vim.api.nvim_win_set_cursor, win, { last, 0 })
    end
  end)
end

return { configure = configure }
