require "nvchad.mappings"

local map = vim.keymap.set

map("n", "<leader>db", "<cmd> DapToggleBreakpoint <CR>", { desc = "Toggle breakpoint" })
map("n", "<leader>dus", function()
  local widgets = require "dap.ui.widgets"
  local sidebar = widgets.sidebar(widgets.scopes)
  sidebar.open()
end, { desc = "Open debugging sidebar" })

map("n", "leader>dus", function()
  require("crates").upgrade_all_crates()
end, { desc = "Open debugging sidebar" })

-- map("n", ";", ":", { desc = "CMD enter command mode" })

-- local dap = require('dap')
map("n", "<Leader>dl", "<cmd>lua require'dap'.step_into()<CR>", { desc = "Debugger step into" })
map("n", "<Leader>dj", "<cmd>lua require'dap'.step_over()<CR>", { desc = "Debugger step over" })
map("n", "<Leader>dk", "<cmd>lua require'dap'.step_out()<CR>", { desc = "Debugger step out" })
map("n", "<Leader>dc", "<cmd>lua require'dap'.continue()<CR>", { desc = "Debugger continue" })
map("n", "<Leader>db", "<cmd>lua require'dap'.toggle_breakpoint()<CR>", { desc = "Debugger toggle breakpoint" })
map(
	"n",
	"<Leader>dd",
	"<cmd>lua require'dap'.set_breakpoint(vim.fn.input('Breakpoint condition: '))<CR>",
	{ desc = "Debugger set conditional breakpoint" }
)
map("n", "<Leader>de", "<cmd>lua require'dap'.terminate()<CR>", { desc = "Debugger reset" })
map("n", "<Leader>dr", "<cmd>lua require'dap'.run_last()<CR>", { desc = "Debugger run last" })

map("n", "x", '"_x', { desc = "Delete single character" })

-- Yank till end of line
map("n", "Y", "y$", { desc = "Yank till end of line" })

-- Kill search highlights
map("n", "<CR>", ":noh<CR>", { desc = "Kill search highlights" })

-- To previous word
map("n", "E", "ge", { desc = "To previous word" })

-- Avoid cutting text pasted over
map("v", "p", '"_dP', { desc = "Paste text" })

-- Movement
map("n", "<c-u>", "<c-u>zz", { desc = "Move up" })
map("n", "<c-d>", "<c-d>zz", { desc = "Move down" })

-- Drag lines
map("n", "<A-j>", "<Esc>:m .+1<CR>==", { desc = "Move current line down" })
map("n", "<A-k>", "<Esc>:m .-2<CR>==", { desc = "Move current line up" })
map("x", "<A-j>", ":move '>+1<CR>gv-gv", { desc = "l" })
map("x", "<A-k>", ":move '<-2<CR>gv-gv", { desc = "" })
map("v", "<A-j>", ":m'>+<CR>gv", { desc = "Move selected lines down" })
map("v", "<A-k>", ":m-2<CR>gv", { desc = "Move selected lines up" })

-- Horizontal line movement
map("v", "<S-h>", "g^", { desc = "Select to end of line" })
map("v", "<S-l>", "g$", { desc = "Select to start of line" })
map("n", "<S-h>", "g^", { desc = "Move to end of line" })
map("n", "<S-l>", "g$", { desc = "Move to start of line" })

-- Indentation
map("v", "<", "<gv", { desc = "Indent backwards" })
map("v", ">", ">gv", { desc = "Indent forwards" })
map("n", "<", "<S-v><<esc>", { desc = "Indent backwards" })
map("n", ">", "<S-v>><esc>", { desc = "Indent forwards" })


-- Claude Code
map("n", "<leader>ac", "<cmd>ClaudeCode<cr>", { desc = "Toggle Claude" })
map("n", "<leader>af", "<cmd>ClaudeCodeFocus<cr>", { desc = "Focus Claude" })
map("v", "<leader>as", "<cmd>ClaudeCodeSend<cr>", { desc = "Send to Claude" })
map("n", "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", { desc = "Add buffer to Claude" })
map("n", "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", { desc = "Accept Claude diff" })
map("n", "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", { desc = "Deny Claude diff" })

map({"n", "v"}, "<leader>c", "<cmd>qa!<CR>", { desc = "Close all" })
map({"n", "v"}, "<leader>e", "<cmd>NvimTreeFocus<CR>", { desc = "Explorer" })
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = args.buf, desc = "Go to definition" })
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { buffer = args.buf, desc = "Rename in project" })
    vim.keymap.set({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, { buffer = args.buf, desc = "Code action" })
    vim.keymap.set("n", "<leader>lr", "<cmd>RustAnalyzer restart<CR>", { buffer = args.buf, desc = "Restart LSP" })
    vim.keymap.set("n", "<leader>ld", function()
      vim.cmd.RustLsp { "flyCheck", "clear" }
      vim.cmd.RustLsp { "flyCheck", "run" }
    end, { buffer = args.buf, desc = "Refresh diagnostics" })
    vim.keymap.set("n", "]d", vim.diagnostic.goto_next, { buffer = args.buf, desc = "Next diagnostic" })
    vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, { buffer = args.buf, desc = "Previous diagnostic" })
    vim.keymap.set("n", "]e", function()
      vim.diagnostic.goto_next({ severity = vim.diagnostic.severity.ERROR })
    end, { buffer = args.buf, desc = "Next error" })
    vim.keymap.set("n", "[e", function()
      vim.diagnostic.goto_prev({ severity = vim.diagnostic.severity.ERROR })
    end, { buffer = args.buf, desc = "Previous error" })
    vim.keymap.set("n", "<leader>lq", vim.diagnostic.setqflist, { buffer = args.buf, desc = "Diagnostics to quickfix" })
    vim.keymap.set("n", "]g", function() require("gitsigns").next_hunk() end, { buffer = args.buf, desc = "Next git change" })
    vim.keymap.set("n", "[g", function() require("gitsigns").prev_hunk() end, { buffer = args.buf, desc = "Previous git change" })
  end,
})

-- LSP rename scoped to current file only
map("n", "<leader>rf", function()
  local params = vim.lsp.util.make_position_params()
  vim.ui.input({ prompt = "Rename to: " }, function(new_name)
    if not new_name or new_name == "" then return end
    params.newName = new_name
    vim.lsp.buf_request(0, "textDocument/rename", params, function(err, result, ctx)
      if err or not result then return end
      local uri = vim.uri_from_bufnr(0)
      if result.changes then
        local filtered = { changes = { [uri] = result.changes[uri] } }
        vim.lsp.util.apply_workspace_edit(filtered, vim.lsp.get_client_by_id(ctx.client_id).offset_encoding)
      elseif result.documentChanges then
        local filtered = { documentChanges = {} }
        for _, change in ipairs(result.documentChanges) do
          if change.textDocument and change.textDocument.uri == uri then
            table.insert(filtered.documentChanges, change)
          end
        end
        vim.lsp.util.apply_workspace_edit(filtered, vim.lsp.get_client_by_id(ctx.client_id).offset_encoding)
      end
    end)
  end)
end, { desc = "Rename in file" })

-- LSP rename scoped to visual selection
map("v", "<leader>rs", function()
  local start_line = vim.fn.line("'<") - 1
  local end_line = vim.fn.line("'>")
  local params = vim.lsp.util.make_position_params()
  vim.ui.input({ prompt = "Rename in selection to: " }, function(new_name)
    if not new_name or new_name == "" then return end
    params.newName = new_name
    vim.lsp.buf_request(0, "textDocument/rename", params, function(err, result, ctx)
      if err or not result then return end
      local uri = vim.uri_from_bufnr(0)
      local encoding = vim.lsp.get_client_by_id(ctx.client_id).offset_encoding
      if result.changes then
        local edits = result.changes[uri]
        if edits then
          local filtered_edits = {}
          for _, edit in ipairs(edits) do
            if edit.range.start.line >= start_line and edit.range["end"].line < end_line then
              table.insert(filtered_edits, edit)
            end
          end
          vim.lsp.util.apply_workspace_edit({ changes = { [uri] = filtered_edits } }, encoding)
        end
      elseif result.documentChanges then
        for _, change in ipairs(result.documentChanges) do
          if change.textDocument and change.textDocument.uri == uri and change.edits then
            local filtered_edits = {}
            for _, edit in ipairs(change.edits) do
              if edit.range.start.line >= start_line and edit.range["end"].line < end_line then
                table.insert(filtered_edits, edit)
              end
            end
            change.edits = filtered_edits
            vim.lsp.util.apply_workspace_edit({ documentChanges = { change } }, encoding)
          end
        end
      end
    end)
  end)
end, { desc = "Rename in selection" })

-- Ctrl+Backspace deletes word in insert mode
map("i", "<C-BS>", "<C-w>", { desc = "Delete word backwards" })
map("i", "<C-H>", "<C-w>", { desc = "Delete word backwards" })

map({"n", "v"}, "<leader>w", "<cmd>w<CR>", { desc = "Save buffer" })
map({"n", "v"}, "<leader>W", "<cmd>wa!<CR>", { desc = "Save all buffers" })

