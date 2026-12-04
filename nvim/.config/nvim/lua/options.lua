local opt = vim.opt

-- No plugin uses remote-plugin providers; silence checkhealth.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- Line numbers
opt.number = true
opt.relativenumber = true

-- Tabs & indentation
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true

-- Display
opt.wrap = false
opt.termguicolors = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.scrolloff = 8
opt.sidescrolloff = 8

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true

-- Behavior
opt.swapfile = false
opt.undofile = true
opt.splitbelow = true
opt.splitright = true
opt.clipboard = "unnamedplus"
-- Devcontainer has no clipboard tool. Yanks go out via OSC 52 through tmux to
-- the terminal (needs `set -g set-clipboard on` in tmux). Pastes do NOT query
-- the terminal: Alacritty ignores OSC 52 reads (osc52 = "OnlyCopy"), which made
-- every `p` stall. They read the unnamed register instead; paste from the host
-- clipboard with Cmd+V. Host keeps auto-detection (pbcopy/pbpaste).
if (vim.uv or vim.loop).fs_stat("/.dockerenv") then
	local osc52 = require("vim.ui.clipboard.osc52")
	local function paste()
		return { vim.fn.split(vim.fn.getreg('"'), "\n"), vim.fn.getregtype('"') }
	end
	vim.g.clipboard = {
		name = "osc52-copy",
		copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
		paste = { ["+"] = paste, ["*"] = paste },
	}
end
opt.mouse = "a"
opt.updatetime = 250
opt.timeoutlen = 300

-- Auto-reload buffers edited outside nvim (e.g. Claude Code in another pane).
-- FocusGained needs `set -g focus-events on` in tmux.
opt.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
	callback = function()
		if vim.fn.getcmdwintype() == "" and vim.fn.mode() ~= "c" then
			vim.cmd("checktime")
		end
	end,
})
vim.api.nvim_create_autocmd("FileChangedShellPost", {
	callback = function()
		vim.notify("File changed on disk, buffer reloaded", vim.log.levels.INFO)
	end,
})
