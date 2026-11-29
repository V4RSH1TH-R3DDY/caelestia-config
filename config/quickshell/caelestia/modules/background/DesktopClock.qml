pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real clockScale: Config.background.desktopClock.scale
    readonly property int dotPitch: Math.max(4, Math.round(Tokens.font.headline.medium.pointSize * clockScale * 0.65))
    readonly property real dotSize: dotPitch * 0.66
    readonly property string timeText: `${String(Time.hours).padStart(2, "0")}:${String(Time.minutes).padStart(2, "0")}:${String(Time.seconds).padStart(2, "0")}`
    readonly property string dateText: `${ordinalDay(Time.date.getDate())} ${Time.format("MMM").toLowerCase()}, ${Time.format("yyyy")}`
    readonly property var glyphs: ({
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "10000", "11110", "00001", "00001", "11110"],
        "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
        ":": ["0", "0", "1", "0", "1", "0", "0"]
    })
    readonly property bool bgEnabled: Config.background.desktopClock.background.enabled
    readonly property bool blurEnabled: bgEnabled && Config.background.desktopClock.background.blur && !GameMode.enabled
    readonly property bool invertColors: Config.background.desktopClock.invertColors
    readonly property bool useLightSet: Colours.light ? !invertColors : invertColors
    readonly property color safePrimary: useLightSet ? Colours.palette.m3primaryContainer : Colours.palette.m3primary
    readonly property color dotColour: invertColors ? Colours.palette.m3surface : Colours.palette.m3onSurface

    function ordinalDay(day: int): string {
        const suffixes = ["th", "st", "nd", "rd"];
        const suffix = day >= 11 && day <= 13 ? "th" : (suffixes[day % 10] ?? "th");
        return `${day}${suffix}`;
    }

    implicitWidth: layout.implicitWidth + (Tokens.padding.large * 4 * root.clockScale)
    implicitHeight: layout.implicitHeight + (Tokens.padding.extraLargeIncreased * root.clockScale)

    Item {
        id: clockContainer

        anchors.fill: parent

        layer.enabled: Config.background.desktopClock.shadow.enabled
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colours.palette.m3shadow
            shadowOpacity: Config.background.desktopClock.shadow.opacity
            shadowBlur: Config.background.desktopClock.shadow.blur
        }

        Loader {
            asynchronous: true
            anchors.fill: parent
            active: root.blurEnabled

            sourceComponent: MultiEffect {
                source: ShaderEffectSource {
                    sourceItem: root.wallpaper
                    sourceRect: Qt.rect(root.absX, root.absY, root.width, root.height)
                }
                maskSource: backgroundPlate
                maskEnabled: true
                blurEnabled: true
                blur: 1
                blurMax: 64
                autoPaddingEnabled: false
            }
        }

        StyledRect {
            id: backgroundPlate

            visible: root.bgEnabled
            anchors.fill: parent
            radius: Tokens.rounding.extraLarge * root.clockScale
            opacity: Config.background.desktopClock.background.opacity
            color: Colours.palette.m3surface

            layer.enabled: root.blurEnabled
        }

        Column {
            id: layout

            anchors.centerIn: parent
            spacing: Tokens.spacing.medium * root.clockScale

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.dotPitch * 0.7

                Repeater {
                    model: root.timeText.length

                    Item {
                        id: glyph

                        required property int index
                        readonly property string character: root.timeText[index]
                        readonly property var pattern: root.glyphs[character]
                        readonly property int columns: pattern[0].length

                        width: (columns - 1) * root.dotPitch + root.dotSize
                        height: (pattern.length - 1) * root.dotPitch + root.dotSize

                        Repeater {
                            model: glyph.pattern.length * glyph.columns

                            Rectangle {
                                required property int index

                                readonly property int row: Math.floor(index / glyph.columns)
                                readonly property int column: index % glyph.columns

                                x: column * root.dotPitch
                                y: row * root.dotPitch
                                width: root.dotSize
                                height: width
                                radius: width / 2
                                visible: glyph.pattern[row][column] === "1"
                                color: glyph.character === ":" ? root.safePrimary : root.dotColour
                            }
                        }
                    }
                }
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.dateText
                font: Tokens.font.label.builders.large.family("IBM Plex Sans").size(18 * root.clockScale).build()
                color: root.dotColour
            }
        }
    }

    Behavior on clockScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }
}
