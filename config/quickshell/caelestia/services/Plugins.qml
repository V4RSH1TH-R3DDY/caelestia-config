pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.I18n
import qs.utils

Singleton {
    id: root

    readonly property string batteryId: "@battery"
    readonly property alias entries: entries
    property int enabledCount
    property bool ready
    property var pending: null
    property string message
    property var loadErrors: ({})

    function acceptsPath(path: var): bool {
        return typeof path === "string" && path.startsWith("/") && path.toLowerCase().endsWith(".qml");
    }

    function hasUnsupportedPath(path: string): bool {
        // Quickshell 0.3.2 can crash at shutdown when a QML URL contains both a hash and whitespace.
        return path.includes("#") && /\s/.test(path);
    }

    function sourceFor(path: string): url {
        if (path === batteryId)
            return Quickshell.shellPath("plugins/Battery.qml");
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
    }

    function indexOf(path: string): int {
        for (let i = 0; i < entries.count; i++) {
            if (entries.get(i).path === path)
                return i;
        }
        return -1;
    }

    function importWidget(path: string): void {
        if (!acceptsPath(path)) {
            message = Tr.tr("Select a local QML file.");
        } else if (hasUnsupportedPath(path)) {
            message = Tr.tr("Rename the widget or move it to a path without both spaces and #.");
        } else if (indexOf(path) >= 0) {
            message = Tr.tr("This widget is already imported.");
        } else {
            save({ path, enabled: false });
        }
    }

    function setEnabled(path: string, enabled: bool): void {
        if (enabled && hasUnsupportedPath(path)) {
            message = Tr.tr("Rename the widget or move it to a path without both spaces and #.");
        } else if (indexOf(path) >= 0) {
            save({ path, enabled });
        }
    }

    function remove(path: string): void {
        if (path !== batteryId && indexOf(path) >= 0)
            save({ path, remove: true });
    }

    function reportLoadError(path: string): void {
        loadErrors = Object.assign({}, loadErrors, { [path]: true });
    }

    function save(change: var): void {
        if (!ready || pending)
            return;

        const next = [];
        for (let i = 0; i < entries.count; i++) {
            const entry = entries.get(i);
            if (entry.path !== change.path)
                next.push({ path: entry.path, enabled: entry.enabled });
            else if (!change.remove)
                next.push({ path: change.path, enabled: change.enabled });
        }
        if (indexOf(change.path) < 0)
            next.push({ path: change.path, enabled: change.enabled });

        pending = change;
        message = "";
        storage.setText(JSON.stringify(next, null, 2) + "\n");
    }

    function finishSave(): void {
        const change = pending;
        const index = indexOf(change.path);
        if (change.remove) {
            if (entries.get(index).enabled)
                enabledCount--;
            entries.remove(index);
        } else if (index < 0) {
            entries.append({ path: change.path, enabled: change.enabled });
        } else if (entries.get(index).enabled !== change.enabled) {
            entries.setProperty(index, "enabled", change.enabled);
            enabledCount += change.enabled ? 1 : -1;
        }

        if (!change.enabled)
            loadErrors = Object.assign({}, loadErrors, { [change.path]: false });

        pending = null;
    }

    ListModel {
        id: entries
    }

    FileView {
        id: storage

        path: `${Paths.config}/plugins.json`
        printErrors: false
        atomicWrites: true

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (!Array.isArray(data))
                    throw new Error("Expected a plugin list");

                const paths = new Set();
                for (const entry of data) {
                    if (!entry || (entry.path !== root.batteryId && !root.acceptsPath(entry.path))
                        || typeof entry.enabled !== "boolean" || paths.has(entry.path))
                        throw new Error("Invalid plugin entry");
                    paths.add(entry.path);
                }

                entries.append({ path: root.batteryId, enabled: data.some(entry => entry.path === root.batteryId && entry.enabled) });
                for (const entry of data) {
                    if (entry.path !== root.batteryId) {
                        const supported = !root.hasUnsupportedPath(entry.path);
                        entries.append({ path: entry.path, enabled: supported && entry.enabled });
                        if (!supported)
                            root.reportLoadError(entry.path);
                    }
                    if (entry.enabled && !root.hasUnsupportedPath(entry.path))
                        root.enabledCount++;
                }
                root.ready = true;
            } catch (error) {
                root.message = Tr.tr("Couldn’t read the plugin list in plugins.json.");
            }
        }

        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                entries.append({ path: root.batteryId, enabled: false });
                root.ready = true;
            } else {
                root.message = Tr.tr("Couldn’t read plugins.json.");
            }
        }

        onSaved: root.finishSave()

        onSaveFailed: {
            root.pending = null;
            root.message = Tr.tr("Couldn’t save the plugin list.");
        }
    }
}
