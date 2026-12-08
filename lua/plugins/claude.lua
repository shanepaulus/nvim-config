return {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    cmd = {
      "ClaudeCode", "ClaudeCodeFocus", "ClaudeCodeSend",
      "ClaudeCodeAdd", "ClaudeCodeDiffAccept", "ClaudeCodeDiffDeny",
    },
    opts = {},
    keys = {
      { "<leader>cc", "<cmd>ClaudeCode<cr>",           desc = "Claude: Toggle" },
      -- Works from any mode, incl. inside the Claude panel (Space goes to Claude there)
      { "<A-c>",      "<cmd>ClaudeCode<cr>",           mode = { "n", "i", "t" }, desc = "Claude: Toggle (Alt+C)" },
      { "<leader>cc", "<cmd>ClaudeCodeSend<cr>",       mode = "x", desc = "Claude: Send selection" },
      { "<leader>cf", "<cmd>ClaudeCodeFocus<cr>",      desc = "Claude: Focus" },
      { "<leader>ca", "<cmd>ClaudeCodeAdd %<cr>",      desc = "Claude: Add current file" },
      { "<leader>ca", "<cmd>ClaudeCodeAdd<cr>",        mode = "x", desc = "Claude: Add selection" },
      { "<leader>cy", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Claude: Accept diff" },
      { "<leader>cn", "<cmd>ClaudeCodeDiffDeny<cr>",   desc = "Claude: Reject diff" },
    },
  },
}
