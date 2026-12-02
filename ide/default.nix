{ ... }:

{
  imports = [
    ./dap-support
    ./git
    ./language-support
    ./lsp-support
    ./project-management
    ./syntax-checkers
    ./citre.nix
    ./direnv.nix
    ./treesit-fold.nix
  ];
}
