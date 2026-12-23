-- init.lua — the nvim adapter of the dots `editor` package.
-- vim is the deployed editor today (the ~/.vimrc carries the config);
-- the day nvim replaces it, this file forwards to the same vimrc so the
-- muscle memory (escape-saves, ctrl-a = shift-A) transfers untouched.
-- Nvim-native extras land HERE afterwards, never in the vimrc.

local vimrc = vim.env.HOME .. "/.vimrc"
if vim.fn.filereadable(vimrc) == 1 then
    vim.cmd("source " .. vimrc)
end
