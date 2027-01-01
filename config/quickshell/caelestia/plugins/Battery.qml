pragma ComponentBehavior: Bound

import Caelestia.Scheme
import QtQuick
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Column {
    id: root

    readonly property bool hasBattery: UPower.displayDevice.isLaptopBattery && UPower.displayDevice.ready
    readonly property int percentage: Math.round(UPower.displayDevice.percentage * 100)

    spacing: Tokens.spacing.small

    StyledText {
        visible: root.hasBattery
        text: Tr.tr("Battery · %1%").arg(root.percentage)
        font: Tokens.font.label.builders.large.family("IBM Plex Sans").build()
        color: Colours.palette.onSurface
    }

    Row {
        visible: root.hasBattery
        spacing: 4

        Repeater {
            model: 20

            Rectangle {
                required property int index

                width: 5
                height: 5
                radius: width / 2
                color: index < Math.ceil(root.percentage / 5) ? Colours.palette.primary : Colours.palette.outlineVariant
            }
        }
    }
}
