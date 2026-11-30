pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.modules.nexus.common
import qs.services
import qs.utils

PageBase {
    id: root

    property var hyprlandPlugins: []
    property string hyprpmError

    function readHyprpmList(output: string): void {
        const plugins = [];
        let repository = "";
        let name = "";
        for (const rawLine of output.replace(/\x1b\[[0-9;]*m/g, "").split("\n")) {
            const line = rawLine.trim().replace(/^[→│└─]+\s*/, "");
            if (line.startsWith("Repository ")) {
                repository = line.slice("Repository ".length).replace(/:$/, "");
            } else if (line.startsWith("Plugin ")) {
                name = line.slice("Plugin ".length);
            } else if (name && line.startsWith("enabled: ")) {
                plugins.push({ name, repository, status: line.slice("enabled: ".length) });
                name = "";
            }
        }
        root.hyprlandPlugins = plugins;
    }

    title: Tr.tr("Plugins")

    readonly property Process hyprpmProcess: Process {
        id: hyprpm

        command: ["/usr/bin/env", "hyprpm", "list"]
        running: true

        stdout: StdioCollector {
            id: hyprpmOutput
        }

        onExited: exitCode => {
            root.hyprpmError = exitCode === 0 ? "" : exitCode === 127
                ? Tr.tr("HyprPM is unavailable")
                : Tr.tr("Couldn’t read the HyprPM plugin list");
            root.readHyprpmList(exitCode === 0 ? hyprpmOutput.text : "");
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Hyprland plugins")
        }

        Repeater {
            model: root.hyprlandPlugins

            InfoRow {
                required property var modelData
                required property int index

                first: index === 0
                icon: "extension"
                label: modelData.name
                subtext: modelData.repository
                value: {
                    switch (modelData.status) {
                    case "true": return Tr.tr("Enabled in HyprPM");
                    case "false": return Tr.tr("Disabled in HyprPM");
                    case "Plugin failed to build": return Tr.tr("Build failed");
                    default: return Tr.tr("Status unknown");
                    }
                }
            }
        }

        InfoRow {
            visible: root.hyprlandPlugins.length === 0
            first: true
            label: hyprpm.running ? Tr.tr("Checking HyprPM…")
                : root.hyprpmError || Tr.tr("No plugins installed through HyprPM")
        }

        RowButton {
            last: true
            icon: "refresh"
            text: Tr.tr("Refresh HyprPM list")
            disabled: hyprpm.running
            onClicked: hyprpm.running = true
        }

        SectionHeader {
            text: Tr.tr("Built-in desktop widgets")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Desktop clock")
            subtext: Tr.tr("Dot-matrix time and date")
            checked: GlobalConfig.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Audio visualiser")
            subtext: Tr.tr("Show audio activity on the wallpaper")
            checked: GlobalConfig.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }

        SectionHeader {
            text: Tr.tr("Widget plugins")
        }

        Repeater {
            model: Plugins.entries

            RowLayout {
                id: pluginRow

                required property string path
                required property var model
                readonly property bool bundled: path === Plugins.batteryId

                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                ToggleRow {
                    first: true
                    last: true
                    text: pluginRow.bundled ? Tr.tr("Battery") : pluginRow.path.split("/").pop().slice(0, -4)
                    subtext: Plugins.loadErrors[pluginRow.path] ? Tr.tr("Couldn’t load this widget")
                        : pluginRow.bundled ? Tr.tr("Dot-matrix battery level") : Paths.shortenHome(pluginRow.path)
                    checked: Plugins.pending?.path === pluginRow.path
                        ? (Plugins.pending.enabled ?? pluginRow.model.enabled) : pluginRow.model.enabled
                    disabled: Plugins.pending !== null
                    onToggled: Plugins.setEnabled(pluginRow.path, checked)
                }

                IconButton {
                    visible: !pluginRow.bundled
                    enabled: Plugins.pending === null
                    icon: "delete"
                    type: IconButton.Tonal
                    Accessible.name: Tr.tr("Remove widget")
                    onClicked: Plugins.remove(pluginRow.path)
                }
            }
        }

        RowButton {
            first: true
            last: true
            icon: "add"
            text: Tr.tr("Import QML widget")
            subtext: Tr.tr("Choose a local widget file you trust")
            disabled: !Plugins.ready || Plugins.pending !== null
            onClicked: picker.open()

            FileDialog {
                id: picker

                title: Tr.tr("Import QML widget")
                filterLabel: Tr.tr("QML widgets")
                filters: ["qml"]
                onAccepted: path => Plugins.importWidget(path)
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.margins: Tokens.padding.small
            visible: text !== ""
            text: Plugins.message
            color: Colours.palette.m3onSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
}
