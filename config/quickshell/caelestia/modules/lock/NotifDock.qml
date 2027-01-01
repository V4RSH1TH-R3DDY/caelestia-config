pragma ComponentBehavior: Bound

import Caelestia.Scheme
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.services

ColumnLayout {
    id: root

    readonly property var unreadByApp: {
        const apps = new Map();
        if (Config.lock.hideNotifs)
            return [];
        for (const notification of Notifs.list) {
            const name = notification.appName;
            const group = apps.get(name) ?? { count: 0, icon: "" };
            group.count++;
            if (!group.icon)
                group.icon = notification.appIcon;
            apps.set(name, group);
        }
        return [...apps.values()];
    }

    anchors.fill: parent
    anchors.margins: Tokens.padding.large
    spacing: Tokens.spacing.medium

    StyledText {
        Layout.fillWidth: true
        text: Tr.tr("Notifications")
        color: Colours.palette.outline
        font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.unreadByApp.length === 0
        text: Config.lock.hideNotifs ? Tr.tr("Unlock for notifications") : Tr.tr("No notifications")
        color: Colours.palette.onSurfaceVariant
        wrapMode: Text.Wrap
    }

    StyledListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: Tokens.spacing.small
        model: root.unreadByApp

        delegate: StyledRect {
            id: entry

            required property var modelData

            width: ListView.view.width
            implicitHeight: iconRow.implicitHeight + Tokens.padding.medium * 2
            color: Colours.tPalette.surfaceContainerHigh

            RowLayout {
                id: iconRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium

                IconImage {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    visible: entry.modelData.icon !== ""
                    source: visible ? Quickshell.iconPath(entry.modelData.icon, "image-missing") : ""
                }

                MaterialIcon {
                    visible: entry.modelData.icon === ""
                    text: "notifications"
                    fontStyle: Tokens.font.icon.medium
                }

                Item { Layout.fillWidth: true }

                StyledText {
                    text: entry.modelData.count.toString()
                    Accessible.name: Tr.trN("%n unread notification", "%n unread notifications", entry.modelData.count)
                    font: Tokens.font.mono.medium
                }
            }
        }
    }
}
