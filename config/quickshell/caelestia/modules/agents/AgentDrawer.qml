pragma ComponentBehavior: Bound

import Caelestia.Scheme
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.components.containers
import qs.services

StyledWindow {
    id: root

    property bool open
    property real slide: open ? 1 : 0

    name: "agents"
    visible: open || slide > 0
    implicitWidth: Math.min(680, Math.round((screen?.width ?? 1280) * 0.55))

    anchors.top: true
    anchors.bottom: true
    anchors.right: true

    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && !panel.pickerVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOpenChanged: {
        if (open) {
            panel.refresh();
            panel.focusProject();
        }
    }

    mask: Region {
        x: panel.x
        width: root.open ? Math.max(0, root.width - panel.x) : 0
        height: root.height
    }

    Item {
        anchors.fill: parent
        clip: true

        AgentPanel {
            id: panel

            x: Math.round((1 - root.slide) * parent.width)
            width: parent.width
            height: parent.height
            onDismissRequested: root.open = false

            StyledRect {
                anchors.fill: parent
                z: -1
                color: Colours.palette.surface
            }
        }
    }

    Behavior on slide {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
