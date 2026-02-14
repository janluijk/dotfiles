require("nvchad.configs.lspconfig").defaults()

-- Suppress rust-analyzer "content modified" errors (error code -32801)
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then return end
    local original = client.handlers or {}
    for _, method in ipairs({ "textDocument/rename", "textDocument/prepareRename" }) do
      local prev = original[method] or vim.lsp.handlers[method]
      client.handlers[method] = function(err, result, ctx, config)
        if err and err.code == -32801 then return end
        return prev(err, result, ctx, config)
      end
    end
  end,
})

vim.lsp.enable { "html", "cssls" }
