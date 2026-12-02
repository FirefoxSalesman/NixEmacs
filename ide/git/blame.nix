{ config, lib, ... }:
{
  options.programs.emacs.init.ide.git-blame.enable =
    lib.mkEnableOption "Enables git blame support via blamer.";
  config.programs.emacs.init.usePackage.blamer =
    lib.mkIf config.programs.emacs.init.ide.git-blame.enable
      {
        enable = true;
        hook = [
          {
            names = [ "find-file" ];
            actions = [ "'blamer-mode" ];
          }
        ];
      };
}
