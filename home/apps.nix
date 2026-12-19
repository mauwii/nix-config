{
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
}
