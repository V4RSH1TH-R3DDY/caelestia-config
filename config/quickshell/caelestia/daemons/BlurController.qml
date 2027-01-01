import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Scheme
import qs.services

Scope {
    id: root

    property bool cooldownPending
    property real lastBaseTransparency

    function hyprColour(colour: color): string {
        return `rgb(${colour.toString().slice(1)})`;
    }

    function reloadHyprRules(): void {
        const rule = `eval hl.layer_rule({ match = { namespace = "caelestia-drawers" }, %1 = %2 })`;
        const blur = Tokens.transparency.enabled && Tokens.transparency.blurEnabled;
        const commands = [rule.arg("blur").arg(blur), rule.arg("ignore_alpha").arg(Math.max(0, Tokens.transparency.base - 0.03))];
        if (Colours.scheme) {
            const active = `0xff${String(Colours.palette.primary).slice(1)}`;
            const inactive = `0xff${String(Colours.palette.outlineVariant).slice(1)}`;
            commands.push(`eval hl.config({ general = { col = { active_border = "${active}", inactive_border = "${inactive}" } } })`);

            const expo = {
                bg_col: hyprColour(Colours.palette.surfaceContainerLowest),
                border_color: hyprColour(Colours.palette.outlineVariant),
                border_color_current: hyprColour(Colours.palette.primary),
                border_color_focus: hyprColour(Colours.palette.primary),
                border_color_hover: hyprColour(Colours.palette.outline)
            };
            const options = Object.entries(expo).map(([key, value]) => `${key} = "${value}"`).join(", ");
            commands.push(`eval for _, plugin in ipairs(hl.get_loaded_plugins()) do if plugin.name == "hyprexpo" then hl.config({ plugin = { hyprexpo = { ${options} } } }) break end end`);
        }
        Hypr.extras.batchMessage(commands);
    }

    Connections {
        target: Colours
        function onSchemeChanged(): void { Qt.callLater(root.requestReloadHyprRules); }
    }

    function requestReloadHyprRules(): void {
        if (cooldownTimer.running) {
            cooldownPending = true;
        } else {
            reloadHyprRules();
            cooldownTimer.restart();
        }
    }

    Component.onCompleted: root.requestReloadHyprRules()

    Connections {
        function onConfigReloaded(): void {
            root.reloadHyprRules();
        }

        target: Hypr
    }

    Connections {
        function onEnabledChanged(): void {
            if (enabled)
                root.requestReloadHyprRules();
            else
                cAnimCompleteTimer.start();
        }

        function onBlurEnabledChanged(): void {
            root.requestReloadHyprRules();
        }

        function onBaseChanged(): void {
            if (root.lastBaseTransparency > Tokens.transparency.base)
                root.requestReloadHyprRules();
            else
                cAnimCompleteTimer.start();
            root.lastBaseTransparency = Tokens.transparency.base;
        }

        target: Tokens.transparency
    }

    Timer {
        id: cooldownTimer

        interval: 30
        onTriggered: {
            if (root.cooldownPending) {
                root.cooldownPending = false;
                root.reloadHyprRules();
                restart();
            }
        }
    }

    Timer {
        id: cAnimCompleteTimer

        interval: Tokens.anim.durations.expressiveSlowEffects
        onTriggered: root.requestReloadHyprRules()
    }
}
