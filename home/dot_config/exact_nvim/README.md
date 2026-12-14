# Neovim Config

Personal Neovim configuration built on Neovim's built-in `vim.pack`, native `vim.lsp.config`, Mason-managed tools, Snacks, Catppuccin, Treesitter, Conform, and per-area plugin modules.

<a href="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim"><img src="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim/badges/plugins?style=flat" /></a>
<a href="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim"><img src="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim/badges/leaderkey?style=flat" /></a>
<a href="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim"><img src="https://dotfyle.com/miszo/dotfiles-home-dotconfig-exactnvim/badges/plugin-manager?style=flat" /></a>

## Requirements

+ Neovim 0.13+
+ Git
+ npm and Go for some build steps (tree-sitter CLI, mermaid-cli, quicktype, Go tools)
+ A working shell environment with language runtimes needed by Mason packages

## Install

The config is deployed by chezmoi from the dotfiles repository:

```sh
chezmoi apply ~/.config/nvim
```

The chezmoi source directory cannot be used directly with `NVIM_APPNAME`, because its directories carry chezmoi prefixes (`exact_lua`).

On the first start, `vim.pack` installs every plugin declared in `lua/miszo/plugins/init.lua` and runs the build steps in `lua/miszo/plugins/build.lua`. Mason tools are installed by `mason-tool-installer.nvim` on startup. Copilot needs a one-time `:LspCopilotSignIn`, run in a buffer the Copilot language server is attached to.

## Structure

+ `init.lua` loads `lua/miszo`, then the config modules and the plugins.
+ `lua/miszo/init.lua` creates the `Miszo` global: `Miszo.config` (data tables) and `Miszo.util` (helpers).
+ `lua/miszo/config/` contains options (including ui2 message routing), keymaps and autocmds.
+ `lua/miszo/config/data/` contains data tables: icons, filetypes, Mason packages, treesitter parsers, Tailwind colours, DAP adapters.
+ `lua/miszo/plugins/init.lua` declares every plugin in one `vim.pack.add` call, then loads one setup file per area: `ui`, `treesitter`, `lsp`, `completion`, `editor`, `coding`, `format`, `git`, `ai`, `debug`, `test`, `lang`.
+ `lua/miszo/plugins/build.lua` runs build steps from a `PackChanged` autocmd.
+ `lua/miszo/util/` contains shared helpers exposed through `Miszo.util`.
+ `lsp/` contains native Neovim LSP server configs.
+ `lua/local_plugins/` contains local plugins (`yank-filepath`, and `neotest-mini-test`, a neotest adapter for mini.test projects).
+ `scripts/` contains maintenance scripts.

## Plugin Management

Plugins are managed by `vim.pack`. All plugins load at startup; there is no lazy-loading layer.

+ `<leader>l` runs `vim.pack.update()`, which fetches updates and shows them in a confirmation tab: `:w` applies them, `q` cancels.
+ `nvim-pack-lock.json` records installed revisions. It is not tracked by chezmoi.
+ To remove a plugin, delete it from `vim.pack.add` and run `:lua vim.pack.del({ 'name' })`.

Update plugins, Mason tools and treesitter parsers from the shell with the `nvim_plugins_update` zsh function.

Useful commands:

+ `:Mason` opens Mason.
+ `:checkhealth vim.pack` checks installed plugins.
+ `:checkhealth vim.lsp` checks LSP health.
+ `:LspCapabilities` shows the current LSP capability health report.
+ `:Format` formats the current buffer through the configured formatter stack.
+ `:FormatInfo` shows formatter information for the current buffer.

## Maintenance

Check local LSP configs against upstream `nvim-lspconfig`:

```sh
scripts/check-lspconfig-drift
```

Check every local LSP config:

```sh
scripts/check-lspconfig-drift --all
```

Show drift for one server:

```sh
scripts/check-lspconfig-drift --diff lsp/tsc.lua
```

Validate startup and LSP health:

```sh
nvim --headless '+checkhealth vim.lsp' +qa
```

Measure startup time:

```sh
nvim --headless --startuptime /tmp/startuptime.log +qa && tail -1 /tmp/startuptime.log
```

## Credits

+ [ThePrimeagen](https://github.com/ThePrimeagen), [TJ DeVries](https://github.com/tjdevries), [Chris Power](https://github.com/cpow), and [Adib Hanna](https://github.com/adibhanna) for their work in the Neovim community.
+ [craftzdog](https://github.com/craftzdog) for the `vim.pack` layout this config follows.
+ [folke](https://github.com/folke) for plugins and ecosystem work.
+ [echasnovski](https://github.com/echasnovski) for the `mini.nvim` plugin suite.
