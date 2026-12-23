local augroup = require"vimrc".augroup()

vim.api.nvim_create_user_command("GitLog", function(opts)
	local bufname = vim.api.nvim_buf_get_name(0)
	vim.cmd.new({
		mods = {
			vertical = opts.smods.vertical,
			split = opts.smods.split,
		}
	})
	vim.fn.jobstart(
		{ "git", "log", "-p", "--follow", "--", bufname },
		{ term = true }
	)
end, {
	nargs = 0,
	desc = "git log -p %",
})

-- TODO FileReadCmd and SourceCmd
vim.api.nvim_create_autocmd({ "BufReadCmd" }, {
	group = augroup,
	pattern = { "*@*" },
	desc = "git show <ref>:<file>",
	callback = function(ev)
		if vim.uv.fs_stat(ev.match) then
			return -- exists
		end

		vim.bo[ev.buf].buftype = "nowrite"
		vim.bo[ev.buf].bufhidden = "delete"

		local path, ref = ev.match:match("(.*)@(.*)")
		ref = ref:gsub(":", "/")
		local exit = vim.system(
			{ "git", "show", ref .. ":./" .. vim.fs.basename(path) },
			{
				cwd = vim.fs.dirname(path),
				stdout = vim.schedule_wrap(function(err, data)
					if data ~= nil then
						vim.api.nvim_buf_set_text(ev.buf, -1, -1, -1, -1, vim.split(data, "\n"))
					else
						-- fix extra empty line at end
						vim.api.nvim_buf_set_lines(ev.buf, -2, -1, true, {})

						-- file loaded, now do post-processing
						vim.bo[ev.buf].modifiable = false

						-- filetype
						local ft, ftfunc = vim.filetype.match({ buf = ev.buf, filename = path })
						if ft then
							vim.bo[ev.buf].filetype = ft
						end
						if ftfunc then
							ftfunc(ev.buf)
						end
					end
				end),
			}
		):wait()

		if exit.stderr ~= "" then
			vim.api.nvim_echo({{ exit.stderr  }}, true, { err = true })
			return
		end
	end,
})

vim.api.nvim_create_user_command("GitShow", function(opts)
	local commit = opts.fargs[1] or "HEAD"
	commit = commit:gsub("/", ":")
	local cursor = vim.api.nvim_win_get_cursor(0)
	vim.cmd.split({
		vim.api.nvim_buf_get_name(0) .. "@" .. commit,
		mods = {
			vertical = opts.smods.vertical,
			split = opts.smods.split,
		}
	})
	-- vim.api.nvim_win_set_cursor(0, cursor)
end, {
	nargs = "?",
	desc = "git show HEAD:%",
})

vim.keymap.set("n", "<leader>gd", function()
	vim.cmd.diffthis()
	vim.cmd.GitShow({ mods = { vertical = true } })
	vim.cmd.diffthis()
end)
