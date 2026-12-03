{
  inputs,
  user,
  config,
  lib,
  pkgs,
  options,
  ...
}:

let
  # Keep the global config readable by apps pinned to Fontconfig 2.17.
  compatFontconfig =
    inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.fontconfig;
  fontconfigConfig = pkgs.symlinkJoin {
    name = "fontconfig-compat";
    paths = config.fonts.fontconfig.confPackages;
    postBuild = ''
      for rule in "$out"/etc/fonts/conf.d/*.conf; do
        case "$(readlink -f "$rule")" in
          ${pkgs.fontconfig.out}/*)
            rm "$rule"
            compatRule="${compatFontconfig.out}/share/fontconfig/conf.avail/''${rule##*/}"
            if [ -f "$compatRule" ]; then
              ln -s "$compatRule" "$rule"
            fi
            ;;
        esac
      done
      rm "$out/etc/fonts/fonts.conf"
      substitute ${compatFontconfig.out}/etc/fonts/fonts.conf "$out/etc/fonts/fonts.conf" \
        --replace-fail /etc/fonts/conf.d "$out/etc/fonts/conf.d"
    '';
  };

  hermesPackages = with pkgs; [
    nix
    jq
    unzip
    bzip2
    xz
    wget
    git
    gnumake
    gcc
    rustc
    cargo
  ];

  hermesGitConfig = pkgs.writeText "hermes-gitconfig" ''
    [user]
      name = ${user.name}
      email = ${user.email}
    [init]
      defaultBranch = main
  '';
in
{
  imports = [
    inputs.xremap.nixosModules.default
    inputs.sops-nix.nixosModules.sops
    (
      { pkgs, ... }@args:
      (import "${inputs.hermes-agent}/nix/nixosModules.nix" {
        inputs = inputs.hermes-agent.inputs // {
          self = inputs.hermes-agent;
        };
      }).flake.nixosModules.default
        (
          args
          // {
            pkgs = pkgs // {
              # Upstream provisioning must overwrite the NodeSource keyring without a TTY.
              writeShellScript =
                name: text:
                pkgs.writeShellScript name (
                  if name == "hermes-container-entrypoint" then
                    lib.replaceStrings [ "gpg --dearmor" ] [ "gpg --batch --yes --dearmor" ] text
                  else
                    text
                );
            };
          }
        )
    )
  ];

  networking.timeServers = options.networking.timeServers.default ++ [ "ntp.nict.jp" ];

  # Bootloader.
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    timeout = 1;
    systemd-boot.configurationLimit = 3;
  };

  systemd.services.systemd-binfmt.enable = false;

  systemd.services.NetworkManager-wait-online.wantedBy = lib.mkForce [ ];
  systemd.services.waydroid-container.wantedBy = lib.mkForce [ ];
  systemd.timers.clamav-freshclam.wantedBy = lib.mkForce [ ];

  # Enable networking
  networking.networkmanager.enable = true;
  networking.modemmanager.enable = false;
  services.hardware.bolt.enable = false;

  # Set your time zone.
  time = {
    timeZone = "Asia/Tokyo"; # ok fuck this setting
    hardwareClockInLocalTime = false;
  };

  # Select internationalisation properties.
  i18n = {
    defaultLocale = "ja_JP.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "ja_JP.UTF-8";
      LC_IDENTIFICATION = "ja_JP.UTF-8";
      LC_MEASUREMENT = "ja_JP.UTF-8";
      LC_MONETARY = "ja_JP.UTF-8";
      LC_NAME = "ja_JP.UTF-8";
      LC_NUMERIC = "ja_JP.UTF-8";
      LC_PAPER = "ja_JP.UTF-8";
      LC_TELEPHONE = "ja_JP.UTF-8";
      LC_TIME = "ja_JP.UTF-8";
    };
    inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5.addons = with pkgs; [
        fcitx5-mozc-ut
        fcitx5-gtk
      ];
      fcitx5.waylandFrontend = true;
    };
  };

  fonts = {
    packages = with pkgs; [
      noto-fonts-cjk-serif
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      nerd-fonts.jetbrains-mono
      nerd-fonts.blex-mono
      roboto
      udev-gothic
    ];

    fontDir.enable = true;
    fontconfig = {
      enable = true;
      defaultFonts = {
        serif = [
          "Noto Serif CJK JP"
          "Noto Color Emoji"
        ];
        sansSerif = [
          "Noto Sans CJK JP"
          "Noto Color Emoji"
        ];
        monospace = [
          "JetBrainsMono Nerd Font"
          "Noto Color Emoji"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
  environment.etc.fonts.source = lib.mkForce "${fontconfigConfig}/etc/fonts";

  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
    attribution = {
      commit = "";
      pr = "";
    };
  };
  environment.sessionVariables.VIBE_INCLUDE_COMMIT_SIGNATURE = "false";

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
      xdg-desktop-portal
    ];
    xdgOpenUsePortal = true;
  };

  services.xremap = {
    enable = true;
    userName = user.name;
    serviceMode = "system";
    config = {
      modmap = [
        {
          name = "CapsLock is Ctrl";
          remap = {
            CapsLock = "Ctrl_L";
          };
        }
      ];
      keymap = [
        {
          name = "Ctrl+H should be enabled on all apps as BackSpace";
          remap = {
            C-h = "Backspace";
          };
          application = {
            not = [
              "Aracritty"
              "Kitty"
              "Wezterm"
            ];
          };
        }
      ];
    };
  };

  #services.timesyncd.enable = true;
  #services.ntp.enable = true;
  services = {
    chrony.enable = true;
    seatd.enable = true;
    flatpak.enable = true;
    blueman.enable = true;
    systembus-notify.enable = true;
    xserver = {
      enable = true;
      xkb = {
        layout = "jp";
        variant = "";
      };
    };
    displayManager = {
      gdm.enable = true;
      autoLogin = {
        enable = true;
        user = user.name;
      };
    };
    desktopManager.gnome.enable = true;
    printing.enable = false;
    avahi.enable = false;
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
      wireplumber = {
        enable = true;
        configPackages = [
          (pkgs.writeTextDir "share/wireplumber/wireplumber.conf.d/51-mitigate-annoying-profile-switch.conf" ''
            wireplumber.settings = {
              bluetooth.autoswitch-to-headset-profile = false
            }

            monitor.bluez.properties = {
              bluez5.roles = [ a2dp_sink a2dp_source ]
            }
          '')
        ];
      };
    };
    tailscale.enable = false;
    openssh.enable = false;
    openssh.generateHostKeys = true;

    clamav = {
      daemon.enable = false;
      updater.enable = true;
    };
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  security.rtkit.enable = true;

  security.sudo.extraRules = [
    {
      users = [ user.name ];
      commands = [
        {
          command = "/run/current-system/sw/bin/podman";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.${user.name} = {
    isNormalUser = true;
    description = "MineArchive";
    extraGroups = [
      "networkmanager"
      "wheel"
      "seat"
    ];
    shell = pkgs.zsh;
  };

  # Workaround for GNOME autologin: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
  systemd = {
    services = {
      "getty@tty1".enable = false;
      "autovt@tty1".enable = false;
      seatd.serviceConfig = {
        Type = lib.mkForce "simple";
        ExecStart = lib.mkForce "${pkgs.seatd}/bin/seatd -u root -g seat -l info";
      };
      # WARP 2026.7 invokes /usr/sbin/nft directly, ignoring the wrapper's PATH.
      warp-svc.serviceConfig = {
        TemporaryFileSystem = [ "/usr" ];
        BindReadOnlyPaths = [
          "/usr/bin:/usr/bin"
          "${pkgs.nftables}/bin/nft:/usr/sbin/nft"
        ];
      };
    };
    packages = [ pkgs.cloudflare-warp ];
    targets.multi-user.wants = [ "warp-svc.service" ];
  };

  # installing systems packages
  environment = {
    systemPackages = with pkgs; [
      tzdata
      zsh
      vim
      wget
      seatd
      kitty
      rustup
      cargo
      fcitx5-gtk
      inputs.swww.packages.${pkgs.stdenv.hostPlatform.system}.swww
      inputs.matugen.packages.${pkgs.stdenv.hostPlatform.system}.default

      libnotify
      # mako
      cloudflare-warp
      sbctl

      sops
      ssh-to-age
      age

      clamav
    ];
    variables.NIXOS_OZONE_WL = "1";
  };

  system.stateVersion = "24.11";

  nix = {
    settings = {
      auto-optimise-store = true;
      download-buffer-size = 21474836480;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        "@wheel"
      ];
      substituters = [ "https://hyprland.cachix.org" ];
      trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    extraOptions = ''
      extra-substituters = https://devenv.cachix.org
      extra-trusted-public-keys = devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=
    '';
  };

  nixpkgs.config.allowUnfree = true;

  hardware.graphics.enable = true;

  networking.firewall = {
    enable = true;

    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
    allowedUDPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
  };

  virtualisation = {
    docker = {
      enable = false;
      rootless = {
        enable = true;
        setSocketVariable = true; # $DOCKER_HOSTを設定
      };
    };

    waydroid = {
      enable = true;
      package = pkgs.waydroid-nftables;
    };
  };

  programs = {
    noisetorch.enable = true;

    appimage = {
      enable = true;
      binfmt = false;
    };

    git = {
      enable = true;
    };

    neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
    };

    zsh = {
      enable = true;
    };

    starship = {
      enable = true;
    };

    fish.enable = true;

    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
    };

    uwsm = {
      enable = true;
      waylandCompositors = {
        hyprland = {
          prettyName = "Hyprland";
          comment = "Hyprland compositor managed by UWSM";
          binPath = "/run/current-system/sw/bin/start-hyprland";
        };
      };
    };

    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        linux-pam
        openssl
        zlib
        curl
        glib
        libgcc
        libGL
        vulkan-loader

        libX11
        libXext
        libXcursor
        libXinerama
        libXrandr
        libXrender
        libXfixes
        libXi

        fontconfig
        freetype
        alsa-lib
      ];
    };
  };

  # ── Secrets (sops-nix) ───────────────────────────────────────────────────
  # Decrypts using this host's own SSH host key (sops.age.sshKeyPaths
  # defaults to /etc/ssh/ssh_host_ed25519_key when present).
  # Edit with: sudo env SOPS_AGE_SSH_PRIVATE_KEY_FILE=/etc/ssh/ssh_host_ed25519_key sops secrets/secrets.yaml
  sops.defaultSopsFile = ../../secrets/secrets.yaml;
  sops.secrets."hermes/openrouter_api_key" = { };
  sops.secrets."env/mistral_vibe_key" = {
    owner = "minearchive";
  };
  sops.templates."hermes-env".content = ''
    OPENROUTER_API_KEY=${config.sops.placeholder."hermes/openrouter_api_key"}
    MISTRAL_VIBE_API_KEY=${config.sops.placeholder."env/mistral_vibe_key"}
  '';

  # Read at shell startup so the key never lands in the Nix store.
  environment.extraInit = ''
    if [ -r ${config.sops.secrets."env/mistral_vibe_key".path} ]; then
      export MISTRAL_API_KEY="$(cat ${config.sops.secrets."env/mistral_vibe_key".path})"
    fi
  '';

  # ── hermes-agent ─────────────────────────────────────────────────────────
  virtualisation.podman.enable = true;

  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    extraPackages = hermesPackages;
    # Unofficial Mistral Vibe model provider; pinned to a commit since it receives the API key.
    extraPlugins = [
      (pkgs.fetchFromGitHub {
        owner = "nebneo";
        repo = "hermes-mistral-vibe";
        name = "mistral-vibe";
        rev = "c0d7bc8d11306e18499c84dd94cc3581de550e55"; # v1.1.0
        hash = "sha256-t8F+AZYE58jyZ9EZtJb8YVFWoHVnkdGHos07aAEbQqI=";
      })
    ];
    environmentFiles = [ config.sops.templates."hermes-env".path ];
    settings.model = {
      default = "deepseek/deepseek-v4-flash";
      provider = "openrouter";
    };
    container = {
      enable = true;
      backend = "podman";
      hostUsers = [ user.name ];
      extraVolumes = [
        "/home/${user.name}/project:/home/hermes/project:rw"
        "/nix/var/nix/daemon-socket:/nix/var/nix/daemon-socket:ro"
        "${hermesGitConfig}:/home/hermes/.gitconfig:ro"
      ];
      extraOptions = [
        "--env"
        "NIX_REMOTE=daemon"
        "--env"
        (lib.escapeShellArg "NIX_CONFIG=experimental-features = nix-command flakes")
        "--env"
        "PATH=/home/hermes/.venv/bin:/home/hermes/.local/bin:${lib.makeBinPath hermesPackages}:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
      ];
    };
  };

  systemd.services.hermes-agent = {
    after = [ "sops-nix.service" ];
    wants = [ "sops-nix.service" ];
  };

  hardware.opentabletdriver.enable = true;

  systemd.user.services.opentabletdriver.wantedBy = lib.mkForce [ ];
}
