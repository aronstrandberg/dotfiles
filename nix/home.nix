# Cross-platform shell, editor and OpenCode config. macOS-only setup (Homebrew,
# fish, defaults) stays in the shell scripts at the repo root.
{ config, lib, pkgs, ... }:
let
  cfg = config.dotfiles;
  repo = ../.;
  # Links into the git checkout, for files that are edited in place or that
  # their program writes to (lazy.nvim updates lazy-lock.json).
  live = path: config.lib.file.mkOutOfStoreSymlink "${cfg.checkout}/${path}";
  starshipNu = pkgs.runCommand "starship.nu" { } ''
    ${lib.getExe pkgs.starship} init nu > $out
  '';
in
{
  options.dotfiles.checkout = lib.mkOption {
    type = lib.types.str;
    default = "${config.home.homeDirectory}/dotfiles";
    description = "Path of the aronstrandberg/dotfiles checkout.";
  };

  config = {
    home.packages = with pkgs; [
      bat
      direnv
      neovim
      nushell
      starship
    ];

    xdg.configFile = {
      "nushell/config.nu".source = "${repo}/nushell/config.nu";
      "nushell/env.nu".source = "${repo}/nushell/env.nu";
      "nushell/prompt-eclm.nu".source = "${repo}/nushell/prompt-eclm.nu";
      "nushell/autoload/direnv.nu".source = "${repo}/nushell/autoload/direnv.nu";
      "starship.toml".source = "${repo}/starship/starship.toml";
      "bat/config".source = "${repo}/bat/config";
      "nvim".source = live "vim/.config/nvim";
      "opencode/skills/engineering-philosophy".source = "${repo}/opencode/skills/engineering-philosophy";
      "opencode/skills/go-coding-standards".source = "${repo}/opencode/skills/go-coding-standards";
    };

    # Copy each OpenCode plugin as real files, matching opencode.sh on macOS.
    # OpenCode 2.4.3 checks that the resolved entrypoint stays inside the lexical
    # plugin directory; Bun resolves symlinks into /nix/store, so symlinked plugins
    # (either directory links or recursive file links) are silently skipped.
    home.activation.opencodePlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      plugins_dir=${lib.escapeShellArg "${config.xdg.configHome}/opencode/plugins"}
      run mkdir -p "$plugins_dir"
      ${lib.concatMapStringsSep "\n" (name: ''
        dest="$plugins_dir/${name}"
        if [ -L "$dest" ]; then run rm -f "$dest"; fi
        run ${lib.getExe pkgs.rsync} -rL --checksum --chmod=Du+rwx,Fu+rw --delete --exclude node_modules \
          ${lib.escapeShellArg "${repo}/opencode/plugins/${name}/"} "$dest/"
      '') [ "gh-prs" "mpl" ]}
    '';

    xdg.dataFile."nushell/vendor/autoload/starship.nu".source = starshipNu;

    home.file.".vimrc".source = "${repo}/vim/.vimrc";
  };
}
