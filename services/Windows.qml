// Windows.qml
// Open windows for the Alt + Tab switcher and the workspace overview.
// The list comes from `hyprctl clients` (most recently used first, with
// workspace and size) and is read again when windows open, close, move or
// get focus. Previews and actions use the window's Wayland handle
// (HyprlandToplevel.wayland): ScreencopyView shows it, activate() focuses
// it (and its workspace), close() closes it.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

Singleton {
  id: root

  // [{ address, title, app, workspace, x, y, width, height, floating, monitor }]
  property var windows: []

  // --- Switcher state ---------------------------------------------------------------
  property bool switcherOpen: false
  property int switcherIndex: 0
  // false: every workspace, true: only the current one
  property bool switcherCurrentOnly: false
  readonly property var switcherList: switcherCurrentOnly
    ? windows.filter(w => w.workspace === (Hyprland.focusedWorkspace?.id ?? -1)) : windows

  // --- Overview state -----------------------------------------------------------------
  property bool overviewOpen: false
  property ShellScreen screen: null

  function refresh(): void {
    clients.running = true;
  }

  Component.onCompleted: refresh()

  Connections {
    target: Hyprland
    function onRawEvent(event: HyprlandEvent): void {
      if (/^(openwindow|closewindow|movewindow|activewindowv2|windowtitle|changefloatingmode)/.test(event.name)) refreshDelay.restart();
    }
  }

  Timer {
    id: refreshDelay
    interval: 120
    onTriggered: root.refresh()
  }

  // Workspaces that end up on another screen's numbers get renumbered
  Connections {
    target: Hyprland
    function onRawEvent(event: HyprlandEvent): void {
      if (/^(createworkspace|moveworkspace|monitoradded|monitorremoved)/.test(event.name)) renumberDelay.restart();
    }
  }

  Timer {
    id: renumberDelay
    interval: 300
    running: true
    onTriggered: root.renumberStrays()
  }

  Process {
    id: clients
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        let list = [];
        try {
          list = JSON.parse(text);
        } catch (e) {
          return;
        }
        root.windows = list
          .filter(c => c.mapped && !c.hidden && c.workspace && c.workspace.id > 0)
          .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
          .map(c => ({
            address: c.address,
            title: c.title || c.initialTitle || c.class,
            app: c.initialClass || c.class || "App",
            workspace: c.workspace.id,
            x: c.at[0], y: c.at[1], width: c.size[0], height: c.size[1],
            floating: c.floating,
            monitor: c.monitor
          }));
      }
    }
  }

  // The live Hyprland object for an address, for previews and actions
  function toplevel(address: string): var {
    const bare = address.replace(/^0x/, "");
    return Hyprland.toplevels.values.find(t => t.address === address || t.address === bare || ("0x" + t.address) === address) ?? null;
  }

  // Through Hyprland, not a Wayland activation request: that one may not
  // switch workspace or screen, so a window elsewhere seemed not to open
  function focus(address: string): void {
    const a = address.startsWith("0x") ? address : "0x" + address;
    Hypr.run("hl.dsp.focus({ window = \"address:" + a + "\" })", "focuswindow address:" + a);
  }

  // --- Workspaces per screen ---------------------------------------------------------------
  // Screens left to right get blocks of ten: 1–10, 11–20, 21–30… so Super + 2
  // on the second screen is workspace 12. Off (Settings → Bar & panels):
  // Super + 2 is workspace 2 everywhere.
  readonly property var screensLeftToRight: Quickshell.screens.slice().sort((a, b) => a.x - b.x)

  function blockOf(monitorName: string): int {
    if (!Config.bar.workspacesPerScreen) return 0;
    const i = screensLeftToRight.findIndex(s => s.name === monitorName);
    return Math.max(0, i) * 10;
  }

  // The number to show for a workspace: 11 is "1" on its screen
  function workspaceLabel(id: int): int {
    if (!Config.bar.workspacesPerScreen || id <= 10) return id;
    return ((id - 1) % 10) + 1;
  }

  // Workspace n (1…10) of the focused screen. A workspace already on this
  // screen that shows as n wins, so older ones (2, 3 on the second screen
  // from before this setting) stay reachable until they are empty.
  function workspaceHere(n: int): int {
    const here = Hyprland.focusedMonitor?.name ?? "";
    const own = blockOf(here) + n;
    if (!Config.bar.workspacesPerScreen) return own;
    const shown = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === here && workspaceLabel(w.id) === n).map(w => w.id);
    return shown.length === 0 || shown.includes(own) ? own : shown[0];
  }

  // A workspace outside its screen's block (one from before this setting, one
  // moved to the other screen, or after a screen was added or removed) takes
  // the same number in its own block: 2 on the second screen becomes 12. It
  // still shows as 2 there, its windows stay put, and Super + 2 on the first
  // screen no longer jumps to it. Skipped when that number is already in use.
  function renumberStrays(): void {
    if (!Config.bar.workspacesPerScreen || !Hyprland.usingLua) return;
    const all = Hyprland.workspaces.values;
    const taken = new Set(all.map(w => w.id));
    let changed = false;
    for (const w of all) {
      const mon = w.monitor?.name ?? "";
      if (w.id <= 0 || mon === "") continue;
      const base = blockOf(mon);
      if (w.id > base && w.id <= base + 10) continue;
      const target = base + workspaceLabel(w.id);
      if (taken.has(target)) continue;
      Hyprland.dispatch("hl.dsp.workspace.change_id({ workspace = \"" + w.id + "\", id = " + target + " })");
      taken.delete(w.id);
      taken.add(target);
      changed = true;
    }
    if (changed) Hyprland.refreshWorkspaces();
  }

  function goToWorkspace(n: int): void {
    Hypr.focusWorkspace(workspaceHere(n));
  }

  function moveToWorkspace(n: int): void {
    const id = workspaceHere(n);
    Hypr.run("hl.dsp.window.move({ workspace = " + id + " })", "movetoworkspace " + id);
  }

  function close(address: string): void {
    const t = toplevel(address);
    if (t && t.wayland) t.wayland.close();
    refreshDelay.restart();
  }

  // Focuses the window, then moves it (Hyprland moves the active window)
  function moveTo(address: string, workspace: int): void {
    focus(address);
    moveDelay.workspace = workspace;
    moveDelay.restart();
  }

  Timer {
    id: moveDelay
    property int workspace: 1
    interval: 120
    onTriggered: {
      Hypr.windowToWorkspace(workspace);
      root.refresh();
    }
  }

  // "firefox" -> "Firefox", "org.gnome.Nautilus" -> "Nautilus"
  function appName(app: string): string {
    const entry = DesktopEntries.heuristicLookup(app);
    if (entry) return entry.name;
    const last = app.split(".").pop();
    return last.charAt(0).toUpperCase() + last.slice(1);
  }

  function appIcon(app: string): string {
    const entry = DesktopEntries.heuristicLookup(app);
    return entry ? entry.icon : app.toLowerCase();
  }

  // --- Switcher -------------------------------------------------------------------------
  // Alt + Tab: open on the second window (the one you came from), or step on
  function switcherStep(step: int): void {
    if (!switcherOpen) {
      refresh();
      switcherIndex = switcherList.length > 1 ? (step > 0 ? 1 : switcherList.length - 1) : 0;
      switcherOpen = true;
      return;
    }
    const n = switcherList.length;
    if (n > 0) switcherIndex = (switcherIndex + step + n) % n;
  }

  // Alt released: go there
  function switcherCommit(): void {
    if (!switcherOpen) return;
    const w = switcherList[switcherIndex];
    switcherOpen = false;
    if (w) focus(w.address);
  }

  function switcherCancel(): void {
    switcherOpen = false;
  }

  function toggleOverview(onScreen: ShellScreen): void {
    if (overviewOpen) {
      overviewOpen = false;
    } else {
      refresh();
      screen = onScreen;
      overviewOpen = true;
    }
  }
}
