---@type LazySpec
return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    opts = function(_, opts)
      opts.filesystem.filtered_items = {
        hide_gitignored = false,
      }
      opts.window.mappings = {
        -- ["z"] = "close_all_nodes",
        ["Z"] = "expand_all_nodes",
        --["Z"] = "expand_all_subnodes",
        -- Like open_with_window_picker, but if there's no window to pick from
        -- (only neo-tree/terminal windows), fall back to `open` (same as <CR>)
        -- instead of failing with "No windows left to pick after filtering".
        ["w"] = {
          function(state)
            local node = state.tree:get_node()
            local has_target = true
            if node and node.type ~= "directory" then
              local ok, filter = pcall(require, "window-picker.filters.default-window-filter")
              if ok then
                local f = filter:new()
                f:set_config(require("window-picker.config").filter_rules)
                has_target = #f:filter_windows(vim.api.nvim_tabpage_list_wins(0)) > 0
              end
            end
            state.commands[has_target and "open_with_window_picker" or "open"](state)
          end,
          desc = "open_with_window_picker",
        },
      }
      return opts
    end,
  },
  {
    "AstroNvim/astrocore",
    ---@type AstroCoreOpts
    opts = {
      mappings = {
        n = {
          ["<Leader>e"] = {
            function() require("neo-tree.command").execute({ toggle = true, reveal_force_cwd = true }) end,
            desc = "Toggle Explorer",
          },
          ["<Leader>o"] = {
            function()
              if vim.bo.filetype == "neo-tree" then
                vim.cmd.wincmd "p"
              else
                require("neo-tree.command").execute({ action = "focus", reveal_force_cwd = true })
              end
            end,
            desc = "Toggle Explorer Focus",
          },
        },
      },
      autocmds = {
        neo_tree_auto_open = {
          {
            event = "VimEnter",
            desc = "Open Neo-tree by default if width > 100",
            callback = function()
              local args = vim.v.argv
              local larg = args[#args]
              -- Do not auto-open when reading from stdin or in diff mode
              if larg == "-" or vim.fn.argv(0) == "-" or vim.opt.diff:get() then
                return
              end
              -- Do not auto-open in headless mode
              if #vim.api.nvim_list_uis() == 0 then
                return
              end
              -- Only auto-open if screen width > 100 columns
              if vim.o.columns <= 100 then
                return
              end

              vim.schedule(function()
                -- If a saved session was restored, respect its saved state
                if package.loaded["resession"] and require("resession").get_current() then
                  return
                end

                -- Check if Neo-tree is already open in current tabpage
                for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                  local buf = vim.api.nvim_win_get_buf(win)
                  if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "neo-tree" then
                    return
                  end
                end

                pcall(function() require("astrocore.rooter").root() end)
                pcall(require("neo-tree.command").execute, {
                  action = "show",
                  source = "filesystem",
                  position = "left",
                  reveal_force_cwd = true,
                })
              end)
            end,
          },
        },
      },
    },
  },
}
