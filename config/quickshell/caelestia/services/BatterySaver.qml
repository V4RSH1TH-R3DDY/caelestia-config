pragma Singleton

import Quickshell

Singleton {
    property alias enabled: state.enabled

    PersistentProperties {
        id: state

        property bool enabled: false

        reloadableId: "batterySaver"
    }
}
