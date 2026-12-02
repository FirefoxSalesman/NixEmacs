{
  pkgs,
  config,
  lib,
  ...
}:

let
  ide = config.programs.emacs.init.ide;
  completions = config.programs.emacs.init.completions;
in
{
  options.programs.emacs.init.ide.languages.java.enable = lib.mkEnableOption "enables java support";

  config = lib.mkIf ide.languages.java.enable {
    programs.emacs.init = {
      ide = {
        treesitter.wantTreesitter = true;
        treesit-fold.enabledModes = lib.mkIf ide.treesit-fold.enable [ "java-ts-mode" ];
      };

      completions.tempel.templates.java-ts-mode = lib.mkIf completions.tempel.enable {
        doc = ''"/**" n> " * " q n " */"'';
        "if" = ''"if (" p ") {" n> q n "}"'';
        class = ''"public class " (p (file-name-base (or (buffer-file-name) (buffer-name)))) " {" n> r> n "}"'';
        method = ''p " " p " " p "(" p ") {" n> q n "}"'';
        while = ''"while (" p ") {" n> q n "}"'';
      };

      tools.apheleia.modeFormatters.java-ts-mode = lib.mkIf (
        config.programs.emacs.init.tools.apheleia.enable && (ide.eglot.enable || ide.lsp.enable)
      ) (lib.mkDefault (if ide.eglot.enable then "eglot" else "lsp"));

      usePackage = {
        java-ts-mode = {
          enable = true;
          babel = lib.mkIf ide.languages.org.enable "java";
          bindLocal.java-ts-mode-map."RET" = lib.mkDefault ''
            (lambda ()
                 (interactive)
                 (nix-emacs/starred-newline "block_comment"))'';
          generalTwoConfig.":n".java-ts-mode-map = lib.mkIf config.programs.emacs.init.keybinds.evil.enable {
            "o" = lib.mkDefault ''
                '(lambda ()
              	  (interactive)
                  (nix-emacs/starred-evil-open 'evil-open-below "block_comment"))'';
            "O" = lib.mkDefault ''
                '(lambda ()
              	  (interactive)
                  (nix-emacs/starred-evil-open 'evil-open-above "block_comment"))'';
          };
          extraPackages =
            if
              ide.lsp.enable || ide.lspce.enable || (ide.lsp-bridge.enable && !ide.dap.enable) || ide.eglot.enable
            then
              with pkgs; [ jdt-language-server ]
            else
              [ ];
          mode = [ ''"\\.java\\'"'' ];
          lsp = ide.lsp.enable;
          eglot = lib.mkIf ide.eglot.enable ''("jdtls" :initializationOptions eglot-jdtls-init-opts)'';
          symex = ide.symex;
          lspce = lib.mkIf ide.lspce.enable ''"java" "jdtls"'';
          # https://github.com/yveszoundi/eglot-java/pull/68/files
          # This was robo-extracted from eglot-java. I would've left it alone if the server actually started properly.
          config = lib.mkIf ide.eglot.enable ''
            (defun eglot-java--make-path (root-dir &rest path-elements)
              "Compose a path from a base folder ROOT-DIR and a set of items PATH-ELEMENTS."
              (let ((new-path          (expand-file-name root-dir))
                    (new-path-elements path-elements))
                (dolist (p new-path-elements)
                  (setq new-path (concat (file-name-as-directory new-path) p)))
                new-path))

            (defun eglot-java--server ()
              "Return the Eglot server responsible for the current project.
            Unlike `eglot-current-server' this also finds the server from
            buffers Eglot does not manage, such as the minibuffer in which
            `consult-eglot-symbols' previews `jdt://' locations."
              (or (eglot-current-server)
                  (when-let* ((project (project-current))
                              (servers (gethash project eglot--servers-by-project)))
                    (car servers))))

            (defun eglot-java--jdt-uri-handler (_operation &rest args)
              "Support Eclipse jdtls `jdt://' uri scheme."
              (let* ((uri (car args))
                     (server (eglot-java--server))
                     (root (or (and server
                                    (ignore-errors
                                      (project-root (eglot--project server))))
                               (when-let* ((project (project-current)))
                                 (project-root project))
                               default-directory))
                     (cache-dir (expand-file-name ".eglot-java" root))
                     (source-file
                      (expand-file-name
                       (eglot-java--make-path
                        cache-dir
                        (save-match-data
                          (when (string-match "jdt://contents/\\(.*?\\)/\\(.*\\)\\.\\(java\\|class\\)\\?" uri)
                            (format "%s.java" (replace-regexp-in-string "/" "." (match-string 2 uri) t t))))))))
                (unless (file-readable-p source-file)
                  (unless server
                    (user-error "No Eglot server available to fetch %s" uri))
                  (let ((content (jsonrpc-request server :java/classFileContents (list :uri uri)))
                        (metadata-file (format "%s.%s.metadata"
                                               (file-name-directory source-file)
                                               (file-name-base source-file))))
                    (unless (file-directory-p cache-dir) (make-directory cache-dir t))
                    (with-temp-file source-file (insert content))
                    (with-temp-file metadata-file (insert uri))))
                source-file))

            (add-to-list 'file-name-handler-alist '("\\`jdt://" . eglot-java--jdt-uri-handler))
          '';
        };

        lsp-java = lib.mkIf ide.lsp.enable {
          enable = true;
          after = [ "lsp-mode" ];
          setopt.lsp-java-prefer-native-command = lib.mkDefault true;
          bindLocal.java-ts-mode-map."C-x C-a" = lib.mkIf ide.dap.enable (lib.mkDefault "dap-java-debug");
          config =
            if ide.dap.enable then
              "(require 'dap-java)"
            else
              ''
                ;; https://github.com/emacs-lsp/lsp-java/issues/487
                    (defun java-server-subdir-for-jar (orig &rest args)
                      "Add nix subdir to `lsp-java-server-install-dir' so that the lsp test
                succeeds."
                      (let ((lsp-java-server-install-dir
                              ;;(expand-file-name "./share/java/jdtls/" lsp-java-server-install-dir)))
                              (expand-file-name "./share/java/jdtls/" "${pkgs.jdt-language-server}")))
                        (apply orig args)))
                    (advice-add 'lsp-java--locate-server-jar :around #'java-server-subdir-for-jar)

                    ;; https://github.com/emacs-lsp/lsp-java/issues/421
                    (defun lsp-java--ls-command () "jdtls")
              '';
        };
      };
    };
  };
}
