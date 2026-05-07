import QtQuick 2.12
import QtQuick.Window 2.2
import Lomiri.Components 1.3

MainView {
    id: root
    objectName: "mainView"
    applicationName: pocoPackageName
    automaticOrientation: true
    width: Screen.width > 0 ? Screen.width : units.gu(54)
    height: Screen.height > 0 ? Screen.height : units.gu(120)

    property string routerStatus: "Loading..."
    property string lastUpdated: ""

    function refreshStatus() {
        var request = new XMLHttpRequest()
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return
            }

            if (request.status === 200) {
                root.routerStatus = request.responseText.trim()
                root.lastUpdated = Qt.formatTime(new Date(), "HH:mm:ss")
            } else {
                root.routerStatus = "Status service unavailable"
            }
        }
        request.open("GET", "http://127.0.0.1:8765/status")
        request.send()
    }

    Component.onCompleted: refreshStatus()

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: root.refreshStatus()
    }

    Rectangle {
        anchors.fill: parent
        color: "#ffd600"

        Column {
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                margins: units.gu(3)
            }
            spacing: units.gu(2)

            Label {
                width: parent.width
                text: "POCO Router"
                horizontalAlignment: Text.AlignHCenter
                color: "#111111"
                font.pixelSize: units.gu(4)
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: statusColumn.height + units.gu(4)
                color: "#111111"
                radius: units.gu(0.8)

                Column {
                    id: statusColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        margins: units.gu(2)
                    }
                    spacing: units.gu(1)

                    Label {
                        width: parent.width
                        text: root.routerStatus
                        color: "#ffffff"
                        font.pixelSize: units.gu(1.75)
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Label {
                        width: parent.width
                        text: root.lastUpdated.length > 0 ? "Updated " + root.lastUpdated : ""
                        color: "#cfcfcf"
                        font.pixelSize: units.gu(1.3)
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Refresh"
                onClicked: root.refreshStatus()
            }
        }
    }
}
