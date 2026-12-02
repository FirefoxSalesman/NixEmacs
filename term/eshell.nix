{
  pkgs,
  config,
  lib,
  ...
}:

let
  terminals = config.programs.emacs.init.terminals;
  keybinds = config.programs.emacs.init.keybinds;
in
{
  options.programs.emacs.init.terminals.eshell =
    lib.mkEnableOption "Enables eshell. Eat & some kind of in-buffer completion are also recommended.";

  config.programs = lib.mkIf terminals.eshell {
    bash.enable = true;
    fish.enable = true;
    emacs.init.usePackage = {
      eshell = {
        enable = true;
        babel = "eshell";
        after = lib.mkIf keybinds.evil.enable [ "evil-collection" ];
        setopt = {
          eshell-buffer-maximum-lines = lib.mkDefault 100;
          eshell-hist-ignoredups = lib.mkDefault true;
          eshell-scroll-to-bottom-on-input = lib.mkDefault "'this";
          eshell-destroy-buffer-when-process-dies = lib.mkDefault true;
        };
        hook = [
          #Save command history when commands are entered
          {
            names = [ "eshell-precommand" ];
            actions = [ "'eshell-save-some-history" ];
          }
          #pfetch
          {
            names = [ "eshell-banner-load" ];
            actions = [
              ''(lambda () (setopt eshell-banner-message (shell-command-to-string "${pkgs.pfetch}/bin/pfetch")))''
            ];
          }
          {
            names = [ "eshell-first-time-mode" ];
            actions = [
              ''
                (lambda () (add-to-list 'eshell-output-filter-functions 'eshell-truncate-buffer)
                           (setenv "TERM" "xterm"))''
            ];
          }
        ];
        config = ''
          (advice-add 'eshell-read-aliases-list :after (lambda (&rest _)
                                        (dolist (alias '(${
                                          lib.optionals (config.home.shellAliases != { }) (
                                            lib.concatStringsSep " " (
                                              lib.mapAttrsToList (n: v: ''("${n}" "${v} $*")'') config.home.shellAliases
                                            )
                                          )
                                        }))
                                                      (add-to-list 'eshell-command-aliases-list alias))))
        '';
        generalOne.global-leader."t" = lib.mkIf keybinds.leader-key.enable "'eshell";
        generalOneConfig.eshell-mode-map = lib.mkIf keybinds.evil.enable {
          "M-${keybinds.evil.keys.up}" = lib.mkDefault "'eshell-previous-matching-input-from-input";
          "M-${keybinds.evil.keys.down}" = lib.mkDefault "'eshell-next-matching-input-from-input";
        };
        generalTwoConfig.local-leader.eshell-mode-map = lib.mkIf keybinds.evil.enable {
          "e" = lib.mkDefault '''(eshell-insert-envvar :which-key "insert environment variable")'';
          "b" = lib.mkDefault '''(eshell-insert-buffer-name :which-key "insert buffer name")'';
        };
      };

      eshell-syntax-highlighting = {
        enable = true;
        hook = [
          {
            names = [ "eshell-mode" ];
            actions = [ "'eshell-syntax-highlighting-global-mode" ];
          }
        ];
      };

      fish-completion = {
        enable = true;
        hook = [
          {
            names = [ "eshell-mode" ];
            actions = [ "'fish-completion-mode" ];
          }
        ];
      };

      eshell-git-prompt = {
        enable = true;
        afterCall = [ "eshell-mode" ];
        config = "(eshell-git-prompt-use-theme 'powerline)";
      };
    };
  };
}
