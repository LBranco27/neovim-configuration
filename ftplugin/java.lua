local function attach()
	if vim.bo.buftype ~= "" or vim.bo.filetype ~= "java" then
		return
	end
	if vim.fn.executable("jdtls") == 0 then
		return vim.notify("Install jdtls in Mason for Java support", vim.log.levels.WARN)
	end
	local root = vim.fs.root(0, { "gradlew", "mvnw", "pom.xml", "settings.gradle", "settings.gradle.kts", ".git" })
	require("jdtls").start_or_attach({
		cmd = { "jdtls" },
		root_dir = root or vim.fn.expand("%:p:h"),
	})
end

-- nvim-jdtls implicitly writes missing files during attachment.
if vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 1 then
	attach()
else
	vim.api.nvim_create_autocmd("BufWritePost", { buffer = 0, once = true, callback = attach })
end
