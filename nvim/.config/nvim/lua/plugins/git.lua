-- PR number and "owner/repo" of the octo PR buffer or review tab in focus.
local function octo_pr()
  local ok, reviews = pcall(require, "octo.reviews")
  local review = ok and reviews.get_current_review()
  if review then
    return review.pull_request.number, review.pull_request.repo
  end
  local buf = require("octo.utils").get_current_buffer()
  if buf and buf:isPullRequest() then
    return buf.number, buf.repo
  end
end

-- Runs the repo's .claude/tools/gh-export.sh (host side, needs gh) on the
-- current octo PR, so a containerized Claude can read .claude/github/pr-<N>/.
-- On success, puts a prompt for Claude on the clipboard.
local function gh_export(with_logs)
  local number, repo = octo_pr()
  if not number then
    vim.notify("Not in an Octo PR buffer or review", vim.log.levels.WARN)
    return
  end

  -- Primary checkout, so it also works from a worktree.
  local common = vim.trim(vim.fn.system({ "git", "rev-parse", "--path-format=absolute", "--git-common-dir" }))
  if vim.v.shell_error ~= 0 then
    vim.notify("Not in a git repo", vim.log.levels.WARN)
    return
  end
  local root = common:gsub("/%.git$", "")
  local script = root .. "/.claude/tools/gh-export.sh"
  if vim.fn.executable(script) ~= 1 then
    vim.notify("No executable " .. script, vim.log.levels.WARN)
    return
  end

  -- The script exports from its own checkout; refuse PRs from another repo.
  local origin = vim.trim(vim.fn.system({ "git", "-C", root, "remote", "get-url", "origin" }))
  if not origin:lower():find(repo:lower(), 1, true) then
    vim.notify(("PR is in %s, but this checkout's origin is %s"):format(repo, origin), vim.log.levels.ERROR)
    return
  end

  local cmd = { script }
  if with_logs then
    table.insert(cmd, "--logs")
  end
  vim.list_extend(cmd, { "pr", tostring(number) })

  vim.notify(("Exporting PR #%d…"):format(number))
  vim.system(cmd, { text = true }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        vim.notify(("gh-export failed (%d):\n%s"):format(res.code, res.stderr or ""), vim.log.levels.ERROR)
        return
      end
      local dir = (".claude/github/pr-%d/"):format(number)
      local prompt = ("Read %s (pr.json, review-threads.json%s) and work through the unresolved review threads on PR #%d.")
        :format(dir, with_logs and ", failed-logs/" or "", number)
      vim.fn.setreg("+", prompt)
      vim.notify(("Exported PR #%d to %s — Claude prompt copied"):format(number, dir))
    end)
  end)
end

return {
  -- Git signs in the gutter
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local map = function(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
        end
        map("n", "]h", gs.next_hunk, "Next hunk")
        map("n", "[h", gs.prev_hunk, "Previous hunk")
        map("n", "<leader>hs", gs.stage_hunk, "Stage hunk")
        map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
        map("n", "<leader>hu", gs.undo_stage_hunk, "Undo stage hunk")
        map("n", "<leader>hS", gs.stage_buffer, "Stage buffer")
        map("n", "<leader>hR", gs.reset_buffer, "Reset buffer")
        map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
        map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Blame line")
      end,
    },
  },

  -- Git commands (:Git, blame, diff)
  {
    "tpope/vim-fugitive",
    cmd = { "Git", "G" },
  },

  -- Tabbed multi-file diff / file history (no credentials needed)
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diff working tree" },
      { "<leader>gD", "<cmd>DiffviewOpen origin/HEAD...HEAD --imply-local<cr>", desc = "Diff branch vs base (PR view)" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Repo history" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diffview" },
      {
        "<leader>gC",
        function()
          local branches = vim.fn.systemlist({
            "git", "for-each-ref", "--sort=-committerdate", "--format=%(refname:short)", "refs/heads/claude/",
          })
          if vim.v.shell_error ~= 0 or #branches == 0 then
            vim.notify("No claude/* branches here", vim.log.levels.INFO)
            return
          end
          vim.ui.select(branches, { prompt = "Review Claude branch" }, function(branch)
            if branch then
              -- three dots: diff against the merge base, like a PR
              vim.cmd("DiffviewOpen HEAD..." .. branch)
            end
          end)
        end,
        desc = "Review a claude/* branch",
      },
    },
    opts = {},
  },

  -- GitHub PRs / issues / reviews (shells out to `gh`; host only)
  {
    "pwntester/octo.nvim",
    cmd = "Octo",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-telescope/telescope.nvim",
    },
    keys = {
      { "<leader>gp", "<cmd>Octo pr list<cr>", desc = "PR list" },
      { "<leader>gP", "<cmd>Octo pr search<cr>", desc = "PR search" },
      { "<leader>gr", "<cmd>Octo review start<cr>", desc = "Start PR review" },
      { "<leader>gR", "<cmd>Octo review resume<cr>", desc = "Resume PR review" },
      { "<leader>gs", "<cmd>Octo review submit<cr>", desc = "Submit PR review" },
      { "<leader>gc", "<cmd>Octo review comments<cr>", desc = "Pending review comments" },
      { "<leader>ge", function() gh_export(false) end, desc = "Export PR for Claude" },
      { "<leader>gE", function() gh_export(true) end, desc = "Export PR + failed CI logs for Claude" },
    },
    opts = {
      picker = "telescope",
      enable_builtin = true, -- plain :Octo opens a command picker
    },
  },
}
