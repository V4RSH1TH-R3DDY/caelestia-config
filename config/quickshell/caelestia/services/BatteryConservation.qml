pragma Singleton

import Quickshell
import Quickshell.Io
import Caelestia.I18n

Singleton {
    id: root

    property string state
    readonly property bool available: state === "0" || state === "1"
    readonly property bool enabled: state === "1"
    readonly property bool busy: readMode.running || writeMode.running

    function refresh(): void {
        if (!busy)
            readMode.running = true;
    }

    function toggle(): void {
        if (!available || busy)
            return;

        writeMode.command = ["/usr/bin/busctl", "--system", "--timeout=10", "call",
            "org.freedesktop.UPower", "/org/freedesktop/UPower/devices/battery_BAT1",
            "org.freedesktop.UPower.Device", "EnableChargeThreshold", "b", enabled ? "false" : "true"];
        writeMode.running = true;
    }

    Process {
        id: readMode

        command: ["/usr/bin/cat", "/sys/bus/platform/drivers/ideapad_acpi/VPC2004:00/conservation_mode"]
        stdout: StdioCollector {
            onStreamFinished: root.state = text.trim()
        }
    }

    Process {
        id: writeMode

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || exitStatus !== 0)
                Quickshell.execDetached(["notify-send", Tr.tr("Battery Conservation"), Tr.tr("Could not change the battery charge limit.")]);
            readMode.running = true;
        }
    }
}
