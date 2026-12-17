# M4 Max, the main Mac
{
  networking.hostName = "atlas";
  networking.computerName = "Atlas";

  # the only CleanMyMac license is on this Mac
  homebrew.casks = [ "cleanmymac" ];

  # the default GPU share of 48 GB (about 36 GiB) leaves too little KV cache for local models; sysctl resets on reboot
  launchd.daemons.gpu-wired-limit.serviceConfig = {
    ProgramArguments = [
      "/usr/sbin/sysctl"
      "iogpu.wired_limit_mb=40960"
    ];
    RunAtLoad = true;
  };
}
