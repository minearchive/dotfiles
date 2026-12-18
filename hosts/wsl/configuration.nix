{
  inputs,
  pkgs,
  ...
}:

# WSL host. Does not import ../shared/configuration.nix: that module is the
# desktop base (bootloader, GDM/GNOME, Steam, Waydroid) and cannot work inside
# WSL; sops-nix is imported here directly instead. NixOS-WSL provides the root
# filesystem and boot.
let
  wslUser = "MineArchive";
in
{
  imports = [
    inputs.nixos-wsl.nixosModules.default
    inputs.sops-nix.nixosModules.sops
  ];

  # No SSH host key in WSL: decrypt with the user's age key instead.
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    age.keyFile = "/home/${wslUser}/.config/sops/age/keys.txt";
    age.sshKeyPaths = [ ];
    # API keys read by pi (pastel/programs/pi.nix).
    secrets."env/openkodo_api_key".owner = wslUser;
    secrets."env/gemini_api_key".owner = wslUser;
  };

  environment.systemPackages = with pkgs; [
    sops
    age
    ssh-to-age
  ];

  wsl = {
    enable = true;
    defaultUser = wslUser;
  };

  networking.hostName = "wsl";

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "ja_JP.UTF-8";

  users.users.${wslUser} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    shell = pkgs.fish;
  };
  users.users.root.hashedPassword = "!";

  programs = {
    fish.enable = true;
    git.enable = true;
    nix-ld.enable = true;
    neovim = {
      enable = true;
      defaultEditor = true;
    };
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "@wheel"
    ];
    download-buffer-size = 21474836480;
  };

  nixpkgs.config.allowUnfree = true;

  # First installed as 25.11 (see the original /etc/nixos/configuration.nix).
  system.stateVersion = "25.11";
}
