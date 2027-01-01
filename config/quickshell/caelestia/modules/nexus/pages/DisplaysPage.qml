pragma ComponentBehavior: Bound

import Caelestia.Scheme
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services
import qs.utils

PageBase {
    id: root

    property var monitors: []
    property string selectedOutput
    property string resolution
    property string mode
    property string mirror
    property var displayScale: "auto"
    property int orientation
    property string placement: "keep"
    property string status
    property bool failed

    readonly property var monitor: monitors.find(m => m.name === selectedOutput)
    readonly property var laptop: monitors.find(m => m.internal && !m.disabled && !m.mirrorOf)
    readonly property var resolutions: monitor ? [...new Set(monitor.modes.map(m => m.resolution))] : []
    readonly property var rates: monitor
        ? monitor.modes.filter(m => m.resolution === resolution).sort((a, b) => b.rate - a.rate)
        : []
    readonly property var scales: {
        const values = [1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3];
        if (monitor?.scale > 0 && !values.includes(monitor.scale))
            values.push(monitor.scale);
        return [{label: Tr.tr("Automatic"), value: "auto"}, ...values.map(s => ({label: s + "×", value: s}))];
    }

    title: Tr.tr("Displays")

    function select(output: string): void {
        selectedOutput = output;
        if (!monitor)
            return;
        const currentResolution = monitor.width + "x" + monitor.height;
        resolution = resolutions.includes(currentResolution) ? currentResolution : resolutions[0] ?? "";
        const currentMode = rates.find(m => Math.abs(m.rate - monitor.refreshRate) < 0.02);
        mode = currentMode?.mode ?? rates[0]?.mode ?? "preferred";
        mirror = monitor.mirrorOf;
        displayScale = monitor.scale > 0 ? monitor.scale : "auto";
        orientation = monitor.transform ?? 0;
        placement = "keep";
    }

    function run(action: string): void {
        if (backend.running)
            return;
        status = "";
        backend.command = ["/usr/bin/python3", Paths.config + "/display-config.py", action];
        if (action === "apply") {
            backend.command = [...backend.command, JSON.stringify({
                output: selectedOutput, mode, scale: displayScale, transform: orientation, placement, mirror
            })];
        }
        backend.running = true;
    }

    Component.onCompleted: run("list")

    readonly property Process displayProcess: Process {
        id: backend

        stdout: StdioCollector {
            id: output
        }

        onExited: exitCode => {
            try {
                const result = JSON.parse(output.text);
                root.failed = Boolean(result.error);
                if (root.failed) {
                    root.status = result.error;
                    return;
                }
                root.monitors = result.monitors;
                const next = root.monitor ?? root.monitors.find(m => m.internal) ?? root.monitors[0];
                root.select(next?.name ?? "");
                root.status = backend.command[2] === "apply" ? Tr.tr("Display settings saved.") : "";
            } catch (error) {
                root.failed = true;
                root.status = Tr.tr("Couldn’t read display settings.");
            }
        }
    }

    readonly property Timer refreshTimer: Timer {
        id: refreshTimer

        interval: 500
        onTriggered: root.run("list")
    }

    readonly property Connections monitorEvents: Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (/^monitor(added|removed)/.test(event.name))
                refreshTimer.restart();
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.medium
        enabled: !backend.running

        SectionHeader {
            first: true
            text: Tr.tr("Connected displays")
        }

        Repeater {
            model: root.monitors

            delegate: Controls.RadioButton {
                id: choice

                required property var modelData

                Layout.fillWidth: true
                checked: root.selectedOutput === modelData.name
                onClicked: root.select(modelData.name)
                Accessible.name: text
                text: (modelData.internal ? Tr.tr("Laptop display") : modelData.description || modelData.name)
                    + "  ·  " + modelData.name
                    + (modelData.disabled ? "  ·  " + Tr.tr("Off")
                    : modelData.mirrorOf ? "  ·  " + Tr.tr("Duplicating %1").arg(modelData.mirrorOf)
                    : "  ·  " + modelData.width + " × " + modelData.height + " @ " + modelData.refreshRate.toFixed(2) + " Hz")

                contentItem: StyledText {
                    leftPadding: choice.indicator.width + choice.spacing
                    text: choice.text
                    wrapMode: Text.Wrap
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.monitors.length === 0 && !backend.running && !root.failed
            text: Tr.tr("No connected displays found.")
        }

        SectionHeader {
            visible: !!root.monitor
            text: Tr.tr("Display settings")
        }

        GridLayout {
            Layout.fillWidth: true
            visible: !!root.monitor
            columns: 2
            rowSpacing: Tokens.spacing.small
            columnSpacing: Tokens.spacing.medium

            StyledText { text: Tr.tr("Display mode") }

            DisplaySelect {
                id: usage

                readonly property bool canMirror: !!root.laptop && root.laptop.name !== root.selectedOutput

                Accessible.name: Tr.tr("Display mode")
                model: (canMirror || root.mirror) ? [Tr.tr("Extend desktop"), Tr.tr("Duplicate laptop display")] : [Tr.tr("Extend desktop")]
                currentIndex: root.mirror ? 1 : 0
                onActivated: index => root.mirror = index === 1 ? root.laptop?.name ?? "" : ""
            }

            StyledText { text: Tr.tr("Resolution") }

            DisplaySelect {
                Accessible.name: Tr.tr("Resolution")
                model: root.resolutions.length ? root.resolutions.map(r => r.replace("x", " × ")) : [Tr.tr("Preferred")]
                currentIndex: root.resolutions.length ? root.resolutions.indexOf(root.resolution) : 0
                enabled: !root.mirror
                onActivated: index => {
                    if (root.resolutions.length) {
                        root.resolution = root.resolutions[index];
                        root.mode = root.rates[0]?.mode ?? "preferred";
                    }
                }
            }

            StyledText { text: Tr.tr("Refresh rate") }

            DisplaySelect {
                Accessible.name: Tr.tr("Refresh rate")
                model: root.rates.length ? root.rates.map(m => m.rate.toFixed(2) + " Hz") : [Tr.tr("Preferred")]
                currentIndex: root.rates.length ? root.rates.findIndex(m => m.mode === root.mode) : 0
                enabled: !root.mirror
                onActivated: index => root.mode = root.rates[index]?.mode ?? "preferred"
            }

            StyledText { text: Tr.tr("Scale") }

            DisplaySelect {
                Accessible.name: Tr.tr("Scale")
                model: root.scales.map(s => s.label)
                currentIndex: root.scales.findIndex(s => s.value === root.displayScale)
                enabled: !root.mirror
                onActivated: index => root.displayScale = root.scales[index].value
            }

            StyledText { text: Tr.tr("Orientation") }

            DisplaySelect {
                Accessible.name: Tr.tr("Orientation")
                model: [
                    Tr.tr("Normal"), Tr.tr("90°"), Tr.tr("180°"), Tr.tr("270°"),
                    Tr.tr("Flipped"), Tr.tr("Flipped 90°"), Tr.tr("Flipped 180°"), Tr.tr("Flipped 270°")
                ]
                currentIndex: root.orientation
                enabled: !root.mirror
                onActivated: index => root.orientation = index
            }

            StyledText { text: Tr.tr("Position") }

            DisplaySelect {
                readonly property var positions: ["keep", "right", "left", "above", "below"]

                Accessible.name: Tr.tr("Position")
                model: [
                    Tr.tr("Keep current position"), Tr.tr("Right of other displays"), Tr.tr("Left of other displays"),
                    Tr.tr("Above other displays"), Tr.tr("Below other displays")
                ]
                currentIndex: positions.indexOf(root.placement)
                enabled: !root.mirror && root.monitors.filter(m => !m.disabled && !m.mirrorOf).some(m => m.name !== root.selectedOutput)
                onActivated: index => root.placement = positions[index]
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: backend.running || root.status.length > 0
            text: backend.running ? Tr.tr("Checking displays…") : root.status
            color: root.failed ? Colours.palette.error : Colours.palette.onSurfaceVariant
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.fillWidth: true

            IconTextButton {
                text: Tr.tr("Refresh")
                icon: "refresh"
                onClicked: root.run("list")
            }

            Item { Layout.fillWidth: true }

            IconTextButton {
                text: Tr.tr("Apply changes")
                icon: "check"
                enabled: !!root.monitor
                onClicked: root.run("apply")
            }
        }
    }

    component DisplaySelect: Controls.ComboBox {
        id: control

        Layout.fillWidth: true
        Layout.preferredWidth: 220
        font: Tokens.font.body.medium
        leftPadding: Tokens.padding.medium
        rightPadding: Tokens.padding.extraLarge * 2

        contentItem: StyledText {
            text: control.displayText
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: StyledRect {
            color: control.hovered ? Colours.tPalette.surfaceContainerHighest : Colours.tPalette.surfaceContainer
            border.width: control.activeFocus ? 1 : 0
            border.color: Colours.palette.primary
            radius: Tokens.rounding.small
        }
    }
}
