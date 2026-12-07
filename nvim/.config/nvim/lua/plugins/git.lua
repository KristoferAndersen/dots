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
    },
    opts = {
      picker = "telescope",
      enable_builtin = true, -- plain :Octo opens a command picker
    },
  },
}
