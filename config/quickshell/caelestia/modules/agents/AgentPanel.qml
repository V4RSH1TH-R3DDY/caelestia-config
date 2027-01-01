pragma ComponentBehavior: Bound

import Caelestia.Scheme
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services
import qs.utils

FocusScope {
    id: root

    property var runners: []
    property var projects: []
    property var layouts: []
    readonly property var agentWindows: {
        const sessions = [];
        for (const window of Hypr.toplevels.values) {
            const client = window.lastIpcObject;
            const id = (client?.initialClass ?? "").match(/^caelestia-agent\.([a-zA-Z0-9_-]+)$/)?.[1];
            const address = String(window.address ?? "").replace(/^0x/, "");
            if (id && client?.mapped && /^[a-fA-F0-9]+$/.test(address))
                sessions.push({ address, label: runners.find(runner => runner.id === id)?.label ?? id, project: client.title ?? "" });
        }
        return sessions;
    }
    property string statusMessage
    property bool statusError
    readonly property string title: Tr.tr("Agents")
    readonly property bool pickerVisible: folderPicker.visible
    readonly property string helper: Paths.config + "/agent-launch.py"
    readonly property list<string> helperCommand: ["python3", helper]

    signal dismissRequested

    function focusProject(): void {
        project.forceActiveFocus();
    }

    function refresh(): void {
        if (backend.running)
            return;
        statusMessage = "";
        backend.command = [...helperCommand, "list"];
        backend.running = true;
    }

    function launchLayout(layout: var): void {
        if (backend.running || !project.text.trim())
            return;
        statusMessage = "";
        backend.command = [...helperCommand, "layout", "--layout", layout.id, "--project=" + project.text.trim()];
        backend.running = true;
    }

    function focusAgent(address: string): void {
        dismissRequested();
        Qt.callLater(() => Hypr.dispatch(`hl.dsp.focus({ window = "address:0x${address}" })`));
    }

    function launch(runner: var, resume: bool): void {
        if (backend.running || !project.text.trim())
            return;

        statusMessage = "";
        backend.command = [...helperCommand, "launch", "--runner", runner.id, "--mode",
            resume ? "resume" : "new", "--project=" + project.text.trim(), "--prompt=" + (resume ? "" : prompt.text)];
        backend.running = true;
    }

    Keys.onEscapePressed: dismissRequested()

    Process {
        id: backend

        stdout: StdioCollector {
            id: output
        }

        onExited: exitCode => {
            try {
                const result = JSON.parse(output.text);
                root.statusError = exitCode !== 0;
                root.statusMessage = result.error || result.message || "";
                if (Array.isArray(result.runners))
                    root.runners = result.runners;
                if (Array.isArray(result.layouts))
                    root.layouts = result.layouts;
                if (Array.isArray(result.projects)) {
                    root.projects = result.projects;
                    if (!project.text)
                        project.text = root.projects[0] || Paths.home;
                }
                if (exitCode === 0 && result.message)
                    root.dismissRequested();
            } catch (error) {
                root.statusError = true;
                root.statusMessage = Tr.tr("Couldn’t run the agent launcher.");
            }
        }
    }

    FolderDialog {
        id: folderPicker

        title: Tr.tr("Choose a project folder")
        onAccepted: project.text = Paths.toLocalFile(selectedFolder)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.extraLargeIncreased
        spacing: Tokens.spacing.large

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font: Tokens.font.headline.medium
            }

            IconButton {
                icon: "refresh"
                type: IconButton.Tonal
                disabled: backend.running
                Accessible.name: Tr.tr("Refresh runners")
                onClicked: root.refresh()
            }

            IconButton {
                icon: "close"
                type: IconButton.Tonal
                Accessible.name: Tr.tr("Close Agents")
                onClicked: root.dismissRequested()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Colours.palette.outlineVariant
        }

        Flickable {
            id: scroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: body.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            clip: true
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            ColumnLayout {
                id: body

                width: scroll.width
                spacing: Tokens.spacing.large

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    StyledTextField {
                        id: project

                        Layout.fillWidth: true
                        type: StyledTextField.Filled
                        placeholderText: Tr.tr("Project folder")
                        Accessible.name: Tr.tr("Project folder")
                    }

                    IconTextButton {
                        icon: "folder_open"
                        text: Tr.tr("Browse")
                        type: IconTextButton.Tonal
                        onClicked: folderPicker.open()
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small
                    visible: root.projects.length > 0

                    Repeater {
                        model: root.projects

                        IconTextButton {
                            required property string modelData

                            icon: "history"
                            text: modelData.replace(/.*\//, "") || "/"
                            type: IconTextButton.Tonal
                            Accessible.name: Tr.tr("Recent project %1").arg(modelData)
                            onClicked: project.text = modelData
                        }
                    }
                }

                StyledText {
                    text: Tr.tr("Project workspace")
                    visible: root.layouts.length > 0
                    font: Tokens.font.label.large
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small
                    visible: root.layouts.length > 0

                    Repeater {
                        model: root.layouts

                        IconTextButton {
                            required property var modelData
                            text: modelData.label
                            icon: "dashboard"
                            type: IconTextButton.Tonal
                            disabled: backend.running || !project.text.trim()
                            onClicked: root.launchLayout(modelData)
                        }
                    }
                }

                StyledText {
                    text: Tr.tr("Open agent windows")
                    visible: root.agentWindows.length > 0
                    font: Tokens.font.label.large
                }

                Repeater {
                    model: root.agentWindows

                    RowButton {
                        required property var modelData

                        first: true
                        last: true
                        icon: "terminal"
                        text: modelData.label
                        subtext: Paths.shortenHome(modelData.project)
                        trailingIcon: "arrow_forward"
                        onClicked: root.focusAgent(modelData.address)
                    }
                }

                StyledText {
                    text: Tr.tr("Initial prompt for a new session")
                    font: Tokens.font.label.large
                }

                Controls.TextArea {
                    id: prompt

                    Layout.fillWidth: true
                    Layout.preferredHeight: 100
                    placeholderText: Tr.tr("Optional")
                    Accessible.name: Tr.tr("Initial prompt")
                    font: Tokens.font.body.medium
                    color: Colours.palette.onSurface
                    placeholderTextColor: Colours.palette.onSurfaceVariant
                    wrapMode: TextEdit.Wrap
                    padding: Tokens.padding.medium
                    background: StyledRect {
                        color: Colours.tPalette.surfaceContainer
                        border.width: prompt.activeFocus ? 1 : 0
                        border.color: Colours.palette.primary
                    }
                }

                Repeater {
                    model: root.runners

                    StyledRect {
                        id: runnerRow

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: runnerLayout.implicitHeight + Tokens.padding.medium * 2
                        color: Colours.tPalette.surfaceContainer

                        RowLayout {
                            id: runnerLayout

                            anchors.fill: parent
                            anchors.margins: Tokens.padding.medium
                            spacing: Tokens.spacing.small

                            StyledText {
                                Layout.fillWidth: true
                                text: runnerRow.modelData.label
                                font: Tokens.font.title.small
                                elide: Text.ElideRight
                            }

                            StyledText {
                                visible: !runnerRow.modelData.available || (!!prompt.text && !runnerRow.modelData.acceptsPrompt)
                                text: runnerRow.modelData.available ? Tr.tr("Clear the prompt to launch") : Tr.tr("Not installed")
                                color: Colours.palette.onSurfaceVariant
                            }

                            IconTextButton {
                                text: Tr.tr("Resume")
                                type: IconTextButton.Tonal
                                visible: runnerRow.modelData.canResume
                                disabled: backend.running || !project.text.trim()
                                onClicked: root.launch(runnerRow.modelData, true)
                            }

                            IconTextButton {
                                text: Tr.tr("New session")
                                icon: "arrow_forward"
                                disabled: backend.running || !runnerRow.modelData.available || !project.text.trim()
                                    || (!!prompt.text && !runnerRow.modelData.acceptsPrompt)
                                onClicked: root.launch(runnerRow.modelData, false)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        visible: !!text
                        text: root.statusMessage
                        color: root.statusError ? Colours.palette.error : Colours.palette.onSurfaceVariant
                        wrapMode: Text.Wrap
                    }

                    IconTextButton {
                        text: Tr.tr("Edit runners")
                        icon: "edit"
                        type: IconTextButton.Tonal
                        onClicked: Quickshell.execDetached(["kitty", "nvim", Paths.config + "/agents.json"])
                    }
                }
            }
        }
    }
}
