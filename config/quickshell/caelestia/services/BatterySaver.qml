pragma Singleton

import Quickshell

Singleton {
    property bool readingMode: false
    property alias enabled: state.enabled

    PersistentProperties {
        id: state

        property bool enabled: false

        reloadableId: "batterySaver"
    }
}
