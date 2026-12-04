{
  config,
  lib,
  pkgs,
  inputs,
  pkgs-2511,
  pkgs-unstable,
  webdev,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # 1. Daftarkan Swap File agar aktif saat boot
  swapDevices = [
    {
      device = "/swapfile";
      size = 16384; # Dalam MB
    }
  ];

  # 2. Tentukan Resume Device (UUID Partisi tempat swapfile berada)
  # dapatkan UUID findmnt -no SOURCE,UUID -T /swapfile
  # dapatkan offset sudo filefrag -v /swapfile | awk '{if($1=="0:") print $4}'
  boot.resumeDevice = "/dev/disk/by-uuid/845841e2-709a-4ce9-a79d-80b11839875a";

  # 3. Berikan Kernel Parameter (UUID dan Offset)
  boot.kernelParams = [
    "resume=UUID=845841e2-709a-4ce9-a79d-80b11839875a"
    "resume_offset=9414656"
  ];

  hardware.enableRedistributableFirmware = true;
  boot.kernelModules = [
    "tp_smapi"
    "acpi_call"
  ];
  # Override default CHARGE_LIMIT=75,80 dari upower (60-upower-battery.hwdb)
  # agar upowerd tidak menimpa balik threshold baterai ke 75/80 saat boot/restart.
  services.udev.extraHwdb = ''
    battery:*:*:dmi:*
     CHARGE_LIMIT=90,95
  '';

  # Membuat systemd service untuk mengisi file sysfs saat booting
  systemd.services.battery-threshold = {
    description = "Set Battery Charge Thresholds";
    wantedBy = [ "multi-user.target" ];
    before = [ "upower.service" ];
    after = [ "systemd-udev-settle.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "root";
      ExecStart = pkgs.writeShellScript "set-battery-threshold" ''
        set -euo pipefail

        bat="/sys/class/power_supply/BAT0"
        for _ in $(${pkgs.coreutils}/bin/seq 1 10); do
          [ -e "$bat/charge_control_end_threshold" ] && break
          ${pkgs.coreutils}/bin/sleep 0.5
        done

        # Naikkan batas atas sementara ke 100 agar penulisan start_threshold selalu valid (start < end),
        # baik saat menaikkan maupun menurunkan threshold.
        echo 100 > "$bat/charge_control_end_threshold"
        echo 90  > "$bat/charge_control_start_threshold"
        echo 95  > "$bat/charge_control_end_threshold"

        ${pkgs.systemd}/bin/udevadm trigger --action=change "$bat" || true
      '';
    };
  };

  networking.hostName = "x230t";
  networking.networkmanager.enable = true;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true; # Menyalakan bluetooth otomatis saat booting

  time.timeZone = "Africa/Cairo";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "id_ID.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.xserver.enable = true;

  # programs.hyprland.enable = true;
  # programs.niri.enable = true;

  # services.xserver.windowManager.dwm.enable = true;

  services.xserver.displayManager.lightdm = {
    enable = false;
    greeters.slick = {
      enable = true;

      draw-user-backgrounds = false;
      extraConfig = ''
        background=${./wallpaper.jpg}
        theme-name=Adwaita-dark
        icon-theme-name=Papirus
        font-name=Ubuntu 11
        cursor-theme-name=Adwaita
        draw-grid=false
      '';
    };
  };
  services.xserver.windowManager.dwm = {
    enable = false;
    package = pkgs.dwm.overrideAttrs (old: {
      src = ./config/chadwm/chadwm;

      buildInputs = old.buildInputs ++ [
        pkgs.imlib2
      ];

      nativeBuildInputs = old.nativeBuildInputs ++ [
        pkgs.pkg-config
      ];
    });
  };
  services.xserver.desktopManager.xfce.enable = false;
  # services.desktopManager.plasma6.enable = true;

  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;

  systemd.user.services.niri-flake-polkit.enable = false;

  users.users.jd = {
    isNormalUser = true;
    # uid = 1000;
    description = "jd";
    extraGroups = [
      "networkmanager"
      "wheel"
      "adbusers"
      "docker"
      "kvm"
    ];
    packages = with pkgs; [ ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  programs.ssh.startAgent = true;

  programs.niri.enable = false;
  programs.dms-shell.enable = false;
  # programs.xwayland.enable = true;
  
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  environment.systemPackages = with pkgs; [
    vim
    tmux
    htop
    wget
    git
    rsync
    android-tools
    rofi
    eww
    xwayland-satellite
    libinput
    flac
    brightnessctl
    wvkbd
    thinkfan
    # auto-cpufreq
    psmisc

    gnome-keyring
    gparted
    exfatprogs
    seahorse

    # alacritty
    # kitty
    wofi
    mpv
    mpvpaper
    file-roller
    strawberry
    inkscape
    telegram-desktop
    pkgs-unstable.vscode
    pkgs-unstable.postman
    pkgs-unstable.firefox
    pkgs-unstable.brave
    vlc
    sublime3
    cava
    zed-editor
    ranger
    st
    dmenu

    feh
    fastfetch
    pfetch
    ntfs3g
    unrar
    p7zip
    ffmpeg
    pkgs-unstable.yt-dlp

    neovim

    arch-install-scripts

    ripgrep
    nil
    nixpkgs-fmt
    webdev.nodejs
    gcc

    # java tools
    jdk

    #rust tools
    rustup
    rust-analyzer
    pkg-config

    #theme
    papirus-icon-theme
    adwaita-icon-theme
    gnome-themes-extra

    #distrobox:
    distrobox
    xhost

    emacs # Menambahkan Emacs dasar
    # ripgrep       # Sangat direkomendasikan oleh Doom | sudah ada
    fd # Sangat direkomendasikan oleh Doom

    python3
    uv
    bento4 # video processing library

    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-ide
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
  ];

  programs.appimage = {
    enable = true;
    # Optional: Enable AppImageLauncher integration
    # appimagelauncherIntegration.enable = true;
    binfmt = true;
  };

  programs.nix-ld.enable = true;
  programs.steam.enable = false;

  programs.obs-studio = {
    enable = true;
    # Optional: Enable Nvidia hardware acceleration
    package = (pkgs.obs-studio.override { cudaSupport = true; });
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs # Wayland screen capture
      obs-vaapi # VA-API hardware encoding
      obs-vkcapture # Vulkan game capture
      obs-pipewire-audio-capture
    ];
  };

  virtualisation.docker = {
    enable = true;
    # kalau dipakai untuk distrobox lebih baik aktifkan ini:
    # rootless = {
    #   enable = true;
    #   setSocketVariable = true;
    # };
  };

  virtualisation.podman = {
    enable = true;
    dockerCompat = false;
  };

  fonts.packages = with pkgs; [
    # nerd-fonts
    nerd-fonts.jetbrains-mono
    nerd-fonts.fira-code
    amiri
    noto-fonts
  ];

  fonts.fontconfig = {
    enable = true;

    # aturan custom
    localConf = ''
      <match>
        <test name="script" compare="eq">
          <string>arab</string>
        </test>
        <edit name="family" mode="assign" binding="strong">
          <string>Amiri</string>
        </edit>
      </match>
    '';
  };

  services.samba = {
    enable = true;
    # Hapus 'securityType' jika menyebabkan eror, karena sekarang masuk ke 'settings'

    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "smbnixos";
        "netbios name" = "smbnixos";
        "security" = "user";
        "hosts allow" = "192.168.122. 127.0.0.1 localhost";
        "hosts deny" = "0.0.0.0/0";
        "guest account" = "nobody";
        "map to guest" = "bad user";
      };
      public = {
        "path" = "/home/jd/Public"; # Pastikan path ini sesuai
        "browseable" = "yes";
        "read only" = "no";
        "guest ok" = "yes";
        "create mask" = "0644";
        "directory mask" = "0755";
      };
    };
  };

  # myLaptop.thinkfan.enable = true;
  myLaptop.autoCpufreq.enable = false;
  myLaptop.autoCpufreq.aggressive = false;
  myLaptop.gnome.enable = false; # Ubah ke true untuk mengaktifkan GNOME

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  system.stateVersion = "24.11";

}
