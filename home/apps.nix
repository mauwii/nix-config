{ lib, ... }:
let
  # fixed, so the default profile survives every switch
  itermProfileGuid = "2FE51D9D-6AB4-47E2-B00F-2A00ECD7DE19";

  # iTerm2 stores a color as sRGB components from 0 to 1
  itermColor = hex: {
    "Color Space" = "sRGB";
    "Red Component" = lib.fromHexString (builtins.substring 1 2 hex) / 255.0;
    "Green Component" = lib.fromHexString (builtins.substring 3 2 hex) / 255.0;
    "Blue Component" = lib.fromHexString (builtins.substring 5 2 hex) / 255.0;
  };

  # Code 2026 Dark from github.com/mbadolato/iTerm2-Color-Schemes; dark in
  # every macOS appearance, no separate light colors
  # Ansi 0-15: black, red, green, yellow, blue, magenta, cyan, white, then the bright ones
  colors = {
    "Ansi 0 Color" = "#202122";
    "Ansi 1 Color" = "#ff7b72";
    "Ansi 2 Color" = "#7ee787";
    "Ansi 3 Color" = "#cd9731";
    "Ansi 4 Color" = "#79c0ff";
    "Ansi 5 Color" = "#d2a8ff";
    "Ansi 6 Color" = "#4ec9b0";
    "Ansi 7 Color" = "#bbbebf";
    "Ansi 8 Color" = "#555555";
    "Ansi 9 Color" = "#ffa198";
    "Ansi 10 Color" = "#91eb99";
    "Ansi 11 Color" = "#ffa657";
    "Ansi 12 Color" = "#a5d6ff";
    "Ansi 13 Color" = "#b267e6";
    "Ansi 14 Color" = "#71d4c0";
    "Ansi 15 Color" = "#ffffff";
    "Background Color" = "#121314";
    "Foreground Color" = "#bbbebf";
    "Bold Color" = "#bbbebf";
    "Cursor Color" = "#bbbebf";
    "Cursor Guide Color" = "#bbbebf";
    "Cursor Text Color" = "#121314";
    "Selected Text Color" = "#ffffff";
    "Selection Color" = "#276782";
  };
in
{
  # explicit, because home-manager never reverts a default it has written
  targets.darwin.defaults."com.googlecode.iterm2" = {
    SUAutomaticallyUpdate = true;
    SUEnableAutomaticChecks = true;
    "Default Bookmark Guid" = itermProfileGuid;
  };

  # Finder reads these at start, so they apply after `killall Finder` or a re-login
  targets.darwin.defaults."com.apple.finder" = {
    FXPreferredViewStyle = "Nlsv"; # list view
    NewWindowTarget = "PfHm"; # home folder
    FXRemoveOldTrashItems = true;
    ShowStatusBar = true;
    _FXSortFoldersFirst = true;
    FinderSpawnTab = false;
    ShowRecentTags = false;
  };
  targets.darwin.defaults."com.apple.desktopservices".DSDontWriteUSBStores = true;

  targets.darwin.defaults."com.apple.ActivityMonitor" = {
    IconType = 6; # CPU history in the Dock icon
    UpdatePeriod = 2;
  };

  # iTerm2 only reads Dynamic Profiles, so the read-only link into the store works
  home.file."Library/Application Support/iTerm2/DynamicProfiles/nix.json".text = builtins.toJSON {
    Profiles = [
      (
        lib.mapAttrs (_: itermColor) colors
        // {
          Name = "Nix";
          Guid = itermProfileGuid;
          # without a parent it inherits from the default profile, which is this one
          "Dynamic Profile Parent Name" = "Default";
          # parent "Default" still has separate colors on; explicit false stops the inheritance
          "Use Separate Colors for Light and Dark Mode" = false;
          "Normal Font" = "FiraCodeNFM-Med 12";
          "ASCII Ligatures" = true;
          "Blinking Cursor" = true;
          "Cursor Smooth Blink" = true;
          "Blink Allowed" = true;
          "Terminal Type" = "xterm-256color";
          Columns = 120;
          Rows = 40;
          # Cmd and Option with arrows and delete edit the line as in macOS text fields
          # key "0x<char>-0x<modifiers>"; Action 10 sends Esc + Text, 11 the hex codes
          "Keyboard Map" = {
            "0x7f-0x100000" = {
              Action = 11;
              Text = "0x15";
            };
            "0x7f-0x80000" = {
              Action = 11;
              Text = "0x1b 0x7f";
            };
            "0xf702-0x280000" = {
              Action = 10;
              Text = "b";
            };
            "0xf702-0x300000" = {
              Action = 11;
              Text = "0x1";
            };
            "0xf703-0x280000" = {
              Action = 10;
              Text = "f";
            };
            "0xf703-0x300000" = {
              Action = 11;
              Text = "0x5";
            };
            "0xf728-0x0" = {
              Action = 11;
              Text = "0x4";
            };
            "0xf728-0x80000" = {
              Action = 10;
              Text = "d";
            };
          };
        }
      )
    ];
  };
}
