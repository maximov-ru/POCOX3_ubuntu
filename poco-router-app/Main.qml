import QtQuick 2.12
import Lomiri.Components 1.3
import Lomiri.Components.ListItems 1.3 as ListItems
import Lomiri.Connectivity 1.0

MainView {
    id: mainView
    objectName: "pocoRouter"
    applicationName: "poco-router"
    width: units.gu(45)
    height: units.gu(75)

    property string statusText: "Loading..."
    property string statusError: ""
    property bool refreshRunning: false

    function refreshStatus() {
        refreshRunning = true;
        statusError = "";
        refreshTimeout.restart();

        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== 4) {
                return;
            }

            refreshRunning = false;
            refreshTimeout.stop();
            if (xhr.status === 200) {
                statusText = xhr.responseText.replace(/\s+$/g, "");
            } else {
                statusError = "Status server returned HTTP " + xhr.status;
            }
        };
        xhr.onerror = function() {
            refreshRunning = false;
            refreshTimeout.stop();
            statusError = "Status server is unavailable";
        };

        xhr.open("GET", "http://127.0.0.1:8765/status");
        xhr.send();
    }

    Component.onCompleted: refreshStatus()

    Timer {
        id: refreshTimeout
        interval: 5000
        repeat: false
        onTriggered: {
            refreshRunning = false;
            statusError = "Status refresh timed out";
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        triggeredOnStart: false
        onTriggered: refreshStatus()
    }

    Page {
        id: page
        title: "POCO Router"

        header: PageHeader {
            id: pageHeader
            title: page.title
            StyleHints {
                foregroundColor: "#ffd600"
                backgroundColor: "#121212"
                dividerColor: "#2a2a2a"
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: pageHeader.height
            color: "#111111"

            Flickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: contentColumn.height + units.gu(4)
                boundsBehavior: Flickable.DragAndOvershootBounds

                Column {
                    id: contentColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        margins: units.gu(2)
                    }
                    spacing: units.gu(1.5)

                    Item {
                        width: parent.width
                        height: units.gu(2)
                    }

                    Rectangle {
                        width: parent.width
                        radius: units.gu(1)
                        color: "#1b1b1b"
                        border.color: "#343434"
                        height: statusBlock.height + units.gu(3)

                        Column {
                            id: statusBlock
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: units.gu(2)
                            }
                            spacing: units.gu(1)

                            Label {
                                text: "Device status"
                                color: "#ffd600"
                                font.weight: Font.DemiBold
                                fontSize: "large"
                            }

                            Label {
                                width: parent.width
                                text: statusError.length ? statusError : statusText
                                color: statusError.length ? "#ff7070" : "#f2f2f2"
                                wrapMode: Text.WordWrap
                                fontSize: "medium"
                            }

                            Label {
                                width: parent.width
                                text: refreshRunning ? "Refreshing..." : "Updated"
                                color: refreshRunning ? "#ffd600" : "#8f8f8f"
                                fontSize: "small"
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        radius: units.gu(1)
                        color: "#1b1b1b"
                        border.color: "#343434"
                        height: hotspotBlock.height + units.gu(4)

                        Column {
                            id: hotspotBlock
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: units.gu(2)
                            }
                            spacing: units.gu(1)

                            Row {
                                width: parent.width
                                height: Math.max(hotspotTitle.height, hotspotSwitch.height)
                                spacing: units.gu(1)

                                Label {
                                    id: hotspotTitle
                                    width: parent.width - hotspotSwitch.width - units.gu(1)
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Hotspot"
                                    color: "#ffd600"
                                    font.weight: Font.DemiBold
                                    fontSize: "large"
                                }

                                Switch {
                                    id: hotspotSwitch
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Connectivity.hotspotEnabled
                                    enabled: Connectivity.hotspotSwitchEnabled
                                    onTriggered: Connectivity.hotspotEnabled = checked
                                }
                            }

                            Label {
                                width: parent.width
                                text: Connectivity.hotspotEnabled ?
                                    "POCOX3-DIRECT is active on 10.42.0.1" :
                                    "POCOX3-DIRECT is off"
                                color: "#f2f2f2"
                                wrapMode: Text.WordWrap
                                fontSize: "medium"
                            }
                        }
                    }

                    Button {
                        width: parent.width
                        text: refreshRunning ? "Refreshing..." : "Refresh"
                        enabled: !refreshRunning
                        color: "#ffd600"
                        onClicked: refreshStatus()
                    }
                }
            }
        }

        Connections {
            target: Connectivity
            function onHotspotEnabledUpdated() {
                hotspotSwitch.checked = Connectivity.hotspotEnabled;
                refreshStatus();
            }
        }
    }
}
