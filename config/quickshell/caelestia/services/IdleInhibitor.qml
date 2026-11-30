pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Singleton {
    id: root

    property alias enabled: props.enabled
    readonly property bool active: enabled && !BatterySaver.enabled
    readonly property alias enabledSince: props.enabledSince

    onActiveChanged: {
        if (active)
            props.enabledSince = new Date();
    }

    PersistentProperties {
        id: props

        property bool enabled: true
        property date enabledSince: new Date()

        reloadableId: "idleInhibitor"
    }

    IdleInhibitor {
        enabled: root.active
        window: PanelWindow {
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            mask: Region {}
        }
    }

    IpcHandler {
        function isEnabled(): bool {
            return root.active;
        }

        function toggle(): void {
            props.enabled = !props.enabled;
        }

        function enable(): void {
            props.enabled = true;
        }

        function disable(): void {
            props.enabled = false;
        }

        target: "idleInhibitor"
    }
}
