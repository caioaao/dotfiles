{ pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../nixos-shared/tailscale.nix
    ../nixos-shared/resolved.nix
  ];

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda"; # adjust for cloud provider

  networking.hostName = "nixos-cloud";
  networking.networkmanager.enable = true;

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.caio = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC8ymV+72Mip8vo3tnHu+8744k8n03jioZEMgKfS+FaF8RW1eDwp1Pu9KUMybBPu2xPqwZpS96aQddlulNCF+oXVm25YC5uJW/tH7iCnE1hS1B3BxZhWnou3oX5yoooLFV/tMl4nTgbCgOLAM0v2yFwkg+LsW8SlsZ3xbxkEQV/id5zgpVXgjMGaD7FMXZJkfk+JDudwyulsPOokGlxFhrWVM/7+skEB0P2lhqfWCZFkquPo7Nd16yVt2w7rgMydO6DiKkQvN32+UytwqYDMSNn4/8NujtgFB7YMYyBS4lrcFAai+8FvLcr93mFnRYUF5HnjR2L35jZCyqBceOPf/TYoqdS0RNBbDEbU/Pp4JaS4hvNfyDyK30gfXOLia7U0ld9/ho3w3+DD3z7aNK231wZ9WYVciW6XVYgi0BiRtrzvRk8a7jF0MOR0UGcDCpnO2NB128daD6HdxeJ7fhgd+WMJnj0yd8JwOpRxMXAGD4WAI5iS0ro3u/eJ9E0Z1chgmkFtX4MPdO1Glh4n92/86+1RsTuC1iJ4XUMaOzZIpIaqAnjKQ0FpCrSnYh7hWzq7raaeeaGjF1d/5/ZabTQe3PUL+Xj1ImUP4DOhins8HLgXSA3SNG2IaGt3w/+vWNCgS4VnASvBzUe7/GWs+C0qKoH+Q+9IyU/So6F8NpEeabCRw== caio machines RSA"
    ];
  };

  services.openssh = {
    enable = true;
    openFirewall = false;
    settings.PasswordAuthentication = false;
  };

  # Only allow SSH through Tailscale
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [];
    interfaces."tailscale0" = {
      allowedTCPPorts = [ 22 ];
    };
  };

  environment.systemPackages = [
    pkgs.ghostty.terminfo
    pkgs.chromium
  ];

  security.sudo.enable = true;
  programs.nix-ld.enable = true;
  programs.mosh.enable = true;

  system.stateVersion = "25.11";
}
