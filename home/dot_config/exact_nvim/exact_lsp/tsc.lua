-- TypeScript 7 native language server (typescript-go). It does not load tsserver plugins.

local ts_preferences = {
  includeCompletionsForModuleExports = true,
  includeCompletionsForImportStatements = true,
  importModuleSpecifier = 'non-relative',
  preferTypeOnlyAutoImports = true,
  quoteStyle = 'single',
  useAliasesForRenames = false,
}

local inlay_hints = {
  enumMemberValues = { enabled = true },
  functionLikeReturnTypes = { enabled = false },
  parameterNames = { enabled = 'literals', suppressWhenArgumentMatchesName = true },
  parameterTypes = { enabled = true },
  propertyDeclarationTypes = { enabled = true },
  variableTypes = { enabled = false },
}

local suggest = {
  completeFunctionCalls = false,
}

local language_settings = {
  suggest = suggest,
  inlayHints = inlay_hints,
  preferences = ts_preferences,
}

---@type vim.lsp.Config
return {
  cmd = { 'tsc', '--lsp', '--stdio' },
  filetypes = {
    'javascript',
    'javascriptreact',
    'javascript.jsx',
    'typescript',
    'typescriptreact',
    'typescript.tsx',
    'astro',
    'svelte',
  },
  -- Lockfiles first, then .git; without a match the server runs in single-file mode.
  root_markers = { { 'package-lock.json', 'yarn.lock', 'pnpm-lock.yaml', 'bun.lockb', 'bun.lock' }, '.git' },
  settings = {
    typescript = language_settings,
    javascript = language_settings,
  },
}
