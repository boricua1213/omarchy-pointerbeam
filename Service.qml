import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// PointerBeam: dims every screen except a circle around the pointer.
//
// Hyprland catches the double tap of Ctrl (see hypr/pointerbeam.lua)
// and calls `omarchy-shell io.github.boricua1213.pointerbeam show <x> <y>` with the pointer's
// global position. The spotlight then follows the pointer, and goes away
// after a moment of stillness or on another double tap. It is click-through:
// the overlay never takes the pointer, so it reads the pointer's position from
// Hyprland (about 60 times a second, only while showing).
Item {
  id: root

  // Global (layout) coordinates of the pointer.
  property real cx: 0
  property real cy: 0

  // `shown` drives the fade; `mapped` keeps the windows up until the fade-out
  // is over.
  property bool shown: false
  property bool mapped: false

  readonly property real spotRadius: Style.space(90)
  readonly property real startRadius: Style.space(420)
  property real radius: spotRadius

  function show(x, y) {
    if (shown) { hide(); return }
    cx = x
    cy = y
    radius = startRadius
    mapped = true
    shown = true
    radius = spotRadius
    stillTimer.restart()
  }

  function hide() {
    if (!shown) return
    shown = false
    // Give Escape back to apps (see hypr/pointerbeam.lua).
    Quickshell.execDetached(["hyprctl", "dispatch", "o.pointerbeam_escape_off"])
    stillTimer.stop()
    unmapTimer.restart()
  }

  function moved(x, y) {
    if (x === cx && y === cy) return
    cx = x
    cy = y
    if (shown) stillTimer.restart()
  }

  // Streams "x, y" lines from Hyprland while the spotlight is up.
  Process {
    running: root.shown
    command: ["sh", "-c", "while hyprctl cursorpos; do sleep 0.016; done"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = line.split(",")
        if (parts.length !== 2) return
        var x = Number(parts[0]), y = Number(parts[1])
        if (isFinite(x) && isFinite(y)) root.moved(x, y)
      }
    }
  }

  Behavior on radius {
    enabled: root.shown
    NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  // Hide once the pointer has been still this long.
  Timer { id: stillTimer; interval: 1400; onTriggered: root.hide() }
  Timer { id: unmapTimer; interval: Style.duration(140) + 20; onTriggered: if (!root.shown) root.mapped = false }

  ShellIpc {
    target: "io.github.boricua1213.pointerbeam"
    function show(x: string, y: string): string {
      var px = Number(x), py = Number(y)
      if (!isFinite(px) || !isFinite(py)) return "bad position"
      root.show(px, py)
      return "ok"
    }
    function hide(): string { root.hide(); return "ok" }
    function position(): string { return root.cx + "," + root.cy }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      visible: root.mapped
      color: "transparent"
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "pointerbeam"
      // Empty input region: clicks and the pointer go straight through.
      mask: Region {}

      // Pointer position relative to this screen.
      readonly property real lx: root.cx - modelData.x
      readonly property real ly: root.cy - modelData.y

      Item {
        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        Behavior on opacity {
          NumberAnimation { duration: Style.duration(root.shown ? 180 : 140); easing.type: Easing.OutCubic }
        }

        // The screen-sized dim with a round hole cut out at the pointer
        // (odd-even fill: the circle inside the rectangle stays clear).
        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            fillColor: Qt.rgba(0, 0, 0, 0.62)
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            PathSvg {
              path: {
                var w = win.width, h = win.height, r = root.radius
                var x0 = win.lx - r, x1 = win.lx + r, y = win.ly
                return "M0 0 H" + w + " V" + h + " H0 Z"
                  + " M" + x0 + " " + y
                  + " A" + r + " " + r + " 0 1 0 " + x1 + " " + y
                  + " A" + r + " " + r + " 0 1 0 " + x0 + " " + y + " Z"
              }
            }
          }
        }

        // Accent ring at the edge of the spotlight.
        Rectangle {
          width: root.radius * 2
          height: width
          x: win.lx - root.radius
          y: win.ly - root.radius
          radius: root.radius
          color: "transparent"
          border.width: Math.max(2, Style.space(3))
          border.color: Commons.Color.accent
          antialiasing: true
        }
      }
    }
  }
}
