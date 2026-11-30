pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.services

Column {
    id: root

    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: Tokens.padding.extraLargeIncreased
    width: Math.min(360, parent.width * 0.4)
    height: Math.min(implicitHeight, parent.height * 0.45)
    clip: true
    spacing: Tokens.spacing.medium

    Repeater {
        model: Plugins.entries

        Loader {
            id: widget

            required property string path
            required property var model

            anchors.right: parent.right
            active: model.enabled
            asynchronous: true
            source: active ? Plugins.sourceFor(path) : ""
            visible: status === Loader.Ready && implicitHeight > 0
            onStatusChanged: {
                if (status === Loader.Error)
                    Plugins.reportLoadError(path);
            }
        }
    }
}
