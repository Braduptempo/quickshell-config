// VideoWallpaper.qml
// A video as wallpaper, played by the shell (Qt Multimedia, FFmpeg): one
// window per screen that has a video in Wallpapers.videos, under all other
// windows, muted and looping. It pauses when nobody can see it: a fullscreen
// window on that screen, the lock screen, and (Settings → Wallpaper) on
// battery. With Live wallpaper off (Settings → Wallpaper, or the tile in
// quick settings) there's no window and no player at all: only the video's
// still frame (awww) shows. Clicks go straight through to the desktop. The
// player itself is VideoPlayer.qml, loaded only when needed (so a missing
// qt6-multimedia only costs the video wallpapers).
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../services"

Variants {
  model: Quickshell.screens

  PanelWindow {
    id: window

    required property ShellScreen modelData
    // Empty while Live wallpaper is off: no window, no player
    readonly property string file: Config.appearance.videoLive ? Wallpapers.videoFor(modelData.name) : ""
    readonly property bool hidden: Lock.locked
      || (Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false)
      || Wallpapers.videoPausedForBattery

    screen: modelData
    visible: file !== ""
    // See-through until the video plays: the still frame (awww) shows meanwhile
    color: "transparent"

    // Not "quickshell…": the glass blur rule shouldn't blur behind a video
    WlrLayershell.namespace: "qs-video-wallpaper"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    mask: Region {}

    // Qt Multimedia only gets loaded here, when there is a video
    Loader {
      anchors.fill: parent
      active: window.file !== ""
      source: "VideoPlayer.qml"
      onLoaded: {
        item["file"] = Qt.binding(() => window.file);
        item["crop"] = Qt.binding(() => Wallpapers.fit !== "fit");
        item["paused"] = Qt.binding(() => window.hidden);
      }
    }
  }
}
