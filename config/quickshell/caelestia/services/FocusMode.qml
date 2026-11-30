pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool active: state.endsAt > 0

    function toggle(): void {
        state.endsAt = active ? 0 : Date.now() + 25 * 60 * 1000;
    }

    PersistentProperties {
        id: state

        property double endsAt
        reloadableId: "focusMode"
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: {
            if (Date.now() >= state.endsAt)
                state.endsAt = 0;
        }
    }
}
