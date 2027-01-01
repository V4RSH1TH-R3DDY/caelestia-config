import Caelestia.Scheme
import "center"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

ColumnLayout {
    id: root

    required property var lock
    readonly property real centerScale: Math.min(1, (lock.screen?.height ?? 1440) / 1440)
    readonly property int centerWidth: Tokens.sizes.lock.centerWidth * centerScale

    Layout.preferredWidth: centerWidth
    Layout.fillWidth: false
    Layout.fillHeight: true

    spacing: Tokens.spacing.largeIncreased

    Item {
        Layout.fillHeight: true
    }

    DotMatrixClock {
        Layout.alignment: Qt.AlignHCenter

        spacing: Tokens.spacing.medium
        dotPitch: Math.max(1, Math.floor(root.centerWidth / 35))
        datePointSize: Math.max(11, 20 * root.centerScale)
        dotColour: Colours.palette.onSurface
        accentColour: Colours.palette.primary
    }

    PasswordInput {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Tokens.spacing.extraLarge
        centerScale: Math.max(0.8, root.centerScale)
        centerWidth: root.centerWidth
        lock: root.lock
    }

    StateMessage {
        Layout.fillWidth: true
        pam: root.lock.pam
    }

    Item {
        Layout.fillHeight: true
    }
}
