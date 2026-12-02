{ config, lib, ... }:
{
  options.programs.emacs.init.ide.git-modes.enable = lib.mkEnableOption "Enables git-modes";
  config.programs.emacs.init.usePackage.git-modes =
    lib.mkIf config.programs.emacs.init.ide.git-modes.enable
      {
        enable = true;
        mode = [
          ''("/\\.gitattributes\\'" . gitattributes-mode)''
          ''("/info/attributes\\'" . gitattributes-mode)''
          ''("/git/attributes\\'" . gitattributes-mode)''
          ''("/\\.gitconfig\\'" . gitconfig-mode)''
          ''("/\\.git/config\\'" . gitconfig-mode)''
          ''("/modules/.*/config\\'" . gitconfig-mode)''
          ''("/git/config\\'" . gitconfig-mode)''
          ''("/\\.gitmodules\\'" . gitconfig-mode)''
          ''("/etc/gitconfig\\'" . gitconfig-mode)''
          ''("/\\.gitignore\\'" . gitignore-mode)''
          ''("/info/exclude\\'" . gitignore-mode)''
          ''("/git/ignore\\'" . gitignore-mode)''
        ];
      };
}
