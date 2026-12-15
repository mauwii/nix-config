# some of these apply only after a re-login
{
  targets.darwin.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowAllExtensions = true;
      # a click in the scroll bar jumps to that spot
      AppleScrollerPagingBehavior = true;
      AppleEnableSwipeNavigateWithScrolls = false;
      NSTableViewDefaultSizeMode = 1; # small sidebar icons
      # reopen an app's windows after quitting it
      NSQuitAlwaysKeepsWindows = true;
      NSCloseAlwaysConfirmsChanges = true;
      AppleMenuBarVisibleInFullscreen = true;
      "com.apple.sound.beep.feedback" = 1;
      "com.apple.trackpad.scaling" = 0.875;
      # set directly: targets.darwin.search also writes Safari's sandboxed domain
      NSPreferredWebServices.NSWebServicesProviderWebSearch = {
        NSDefaultDisplayName = "DuckDuckGo";
        NSProviderIdentifier = "com.duckduckgo";
      };
    };

    "com.apple.WindowManager" = {
      EnableTilingByEdgeDrag = false;
      EnableTopTilingByEdgeDrag = false;
      EnableTiledWindowMargins = false;
      StandardHideDesktopIcons = true;
    };

    "com.apple.menuextra.clock" = {
      ShowDate = 1; # always
      ShowDayOfMonth = false;
      FlashDateSeparators = true;
    };

    "com.apple.controlcenter".AutoHideMenuBarOption = 3; # never hide the menu bar

    # firm click; the built-in trackpad only
    "com.apple.AppleMultitouchTrackpad" = {
      FirstClickThreshold = 2;
      SecondClickThreshold = 2;
    };
  };

  targets.darwin.currentHostDefaults = {
    "com.apple.controlcenter".BatteryShowPercentage = true;
    "com.apple.screensaver".idleTime = 600;
  };
}
