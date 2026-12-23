// TaskLine.qml
// One task from the agenda app: a box, the title, and "Late" when its day has
// passed. A click opens the app.
import QtQuick
import QtQuick.Layouts
import "../../config"
import "../../components"
import "../../services"

Item {
  id: root

  required property var modelData
  readonly property bool late: modelData.due < new Date(Time.date.getFullYear(), Time.date.getMonth(), Time.date.getDate()).getTime()

  implicitHeight: 20

  Accessible.role: Accessible.Button
  Accessible.name: "Task: " + modelData.title + (late ? ", late" : "")

  RowLayout {
    anchors.fill: parent
    spacing: 8
    Rectangle {
      implicitWidth: 11
      implicitHeight: 11
      radius: Theme.r(3)
      color: "transparent"
      border.width: 1
      border.color: root.late ? Theme.error : Theme.subtext
    }
    Label {
      Layout.fillWidth: true
      text: root.modelData.title
      font.pixelSize: Theme.font.small
      font.underline: mouse.containsMouse
      elide: Text.ElideRight
    }
    Label { visible: root.late; text: "Late"; color: Theme.error; font.pixelSize: Theme.font.label }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      Panels.closeClockPanel();
      Calendar.openAgenda();
    }
  }
}
