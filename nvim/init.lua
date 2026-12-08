-- Basic editor options
vim.opt.number = true          -- Show line numbers
vim.opt.relativenumber = true  -- Show relative line numbers

vim.opt.shiftwidth = 4         -- Size of an indent
vim.opt.tabstop = 4            -- Number of spaces a tab counts for
vim.opt.expandtab = true       -- Convert tabs to spaces
vim.opt.smartindent = true     -- Insert indents automatically

vim.opt.wrap = false           -- Disable line wrap
vim.opt.cursorline = true      -- Highlight the current line
vim.opt.termguicolors = true   -- Enable 24-bit RGB colors
vim.opt.ignorecase = true      -- Ignore case in search patterns
vim.opt.smartcase = true       -- Override ignorecase if search contains capitals

-- Leader keys
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- nvim-lspconfig provides the server definitions; Neovim provides the LSP client.
-- vim.pack is Neovim's built-in package manager (Neovim 0.12+).
vim.pack.add({
    { src = "https://github.com/neovim/nvim-lspconfig" },
})

-- Make LSP diagnostics visible and readable.
vim.diagnostic.config({
    virtual_text = true,
    signs = true,
    underline = true,
    update_in_insert = false,
    severity_sort = true,
    float = { border = "rounded" },
})

-- Built-in LSP completion menu.
vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- Lua language server: LuaJIT is the runtime used by Neovim.
vim.lsp.config("lua_ls", {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = {
        ".luarc.json",
        ".luarc.jsonc",
        ".luacheckrc",
        ".stylua.toml",
        "stylua.toml",
        ".git",
    },
    workspace_required = false, -- Also attach to standalone Lua files.
    settings = {
        Lua = {
            runtime = {
                version = "LuaJIT",
            },
            diagnostics = {
                -- Prevent false `undefined global 'vim'` warnings in Neovim config.
                globals = { "vim" },
            },
            workspace = {
                -- Make Neovim's built-in API and runtime files available to LuaLS.
                library = { vim.env.VIMRUNTIME },
                checkThirdParty = false,
            },
            completion = {
                callSnippet = "Replace",
            },
            hint = {
                enable = true,
            },
        },
    },
})

-- Taplo language server: `stdio` is the LSP transport mode.
-- `run` is not a valid Taplo LSP subcommand.
vim.lsp.config("taplo", {
    cmd = { "taplo", "lsp", "stdio" },
    filetypes = { "toml" },

    root_dir = function(bufnr, on_dir)
        local filename = vim.api.nvim_buf_get_name(bufnr)
        local root = vim.fs.root(filename, { '.git' })

        -- Use the file's directory when no Git root exists.
        on_dir(root or vim.fs.dirname(filename))
    end,
})

-- Add buffer-local shortcuts when an LSP attaches.
local lsp_group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true })
vim.api.nvim_create_autocmd("LspAttach", {
    group = lsp_group,
    callback = function(event)
        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if not client then
            return
        end

        local opts = { buffer = event.buf, silent = true }
        local function map(mode, lhs, rhs, description)
            vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", opts, {
                desc = description,
            }))
        end

        map("n", "gd", vim.lsp.buf.definition, "LSP: Go to definition")
        map("n", "gD", vim.lsp.buf.declaration, "LSP: Go to declaration")
        map("n", "K", vim.lsp.buf.hover, "LSP: Hover documentation")
        map("i", "<C-k>", vim.lsp.buf.signature_help, "LSP: Signature help")
        map("n", "<leader>rn", vim.lsp.buf.rename, "LSP: Rename symbol")
        map("n", "<leader>ca", vim.lsp.buf.code_action, "LSP: Code action")
        map("n", "<leader>e", vim.diagnostic.open_float, "Diagnostics: Show details")
        map("n", "[d", function()
            vim.diagnostic.jump({ count = -1, float = true })
        end, "Diagnostics: Previous")
        map("n", "]d", function()
            vim.diagnostic.jump({ count = 1, float = true })
        end, "Diagnostics: Next")

        -- Enable completion only for clients that provide it.
        if client:supports_method("textDocument/completion", event.buf) then
            vim.lsp.completion.enable(true, client.id, event.buf, {
                autotrigger = true,
            })
            map("i", "<C-Space>", vim.lsp.completion.get, "LSP: Trigger completion")
        end

        -- LuaLS can provide inlay hints for inferred types and parameter names.
        if client:supports_method("textDocument/inlayHint", event.buf) then
            vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
            map("n", "<leader>uh", function()
                local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
                vim.lsp.inlay_hint.enable(not enabled, { bufnr = event.buf })
            end, "LSP: Toggle inlay hints")
        end

        -- Add a format shortcut only when this server actually supports formatting.
        if client:supports_method("textDocument/formatting", event.buf) then
            map("n", "<leader>f", function()
                vim.lsp.buf.format({
                    bufnr = event.buf,
                    async = true,
                    filter = function(format_client)
                        return format_client.id == client.id
                    end,
                })
            end, "LSP: Format buffer")
        end
    end,
})

-- Enable both language servers.
vim.lsp.enable({ "lua_ls", "taplo" })
