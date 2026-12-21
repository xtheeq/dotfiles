pragma Singleton

import QtQuick
import Quickshell

// The shell's design tokens, ported from the OpenCode theme that Hex, Rune and
// the rest of the Anomaly stack draw with (rune/themes/opencode). Views never
// write a colour literal: they name a token here instead.
//
// Appearance follows the system colour scheme, and can be forced with
// QS_APPEARANCE=light or QS_APPEARANCE=dark in the shell's environment.
QtObject {
	id: theme

	// ---- appearance ---------------------------------------------------------

	readonly property string forcedAppearance: (Quickshell.env("QS_APPEARANCE") || "").toLowerCase()
	readonly property bool dark: forcedAppearance === "dark" ? true
		: forcedAppearance === "light" ? false
		: Qt.styleHints.colorScheme !== Qt.ColorScheme.Light

	// ---- colours: background ------------------------------------------------

	readonly property color bgBase: dark ? "#161616" : "#ffffff"
	readonly property color bgDeep: dark ? "#080808" : "#fafafa"
	readonly property color bgInverse: dark ? "#ffffff" : "#161616"
	readonly property color layer1: dark ? "#242424" : "#fafafa"
	readonly property color layer2: dark ? "#2e2e2e" : "#f2f2f2"
	readonly property color layer3: dark ? "#3a3a3a" : "#eeeeee"
	readonly property color layer4: dark ? "#5c5c5c" : "#dbdbdb"
	readonly property color bgContrast: dark ? "#5c5c5c" : "#242424"
	readonly property color bgAccent: "#3b5cf6"
	readonly property color bgButtonNeutral: dark ? "#ffffff0f" : "#ffffff"
	readonly property color bgIconButtonContrast: dark ? "#dbdbdb" : "#242424"

	// ---- colours: text ------------------------------------------------------

	readonly property color textBase: dark ? "#fafafa" : "#161616"
	readonly property color textMuted: dark ? "#aeaeae" : "#5c5c5c"
	readonly property color textFaint: dark ? "#808080" : "#808080"
	readonly property color textAccent: dark ? "#a2bcff" : "#3b5cf6"
	readonly property color textAccentHover: dark ? "#c3d4fd" : "#0b34f4"
	readonly property color textContrast: "#ffffff"
	readonly property color textInverse: dark ? "#161616" : "#ffffff"
	readonly property color onAccent: textContrast

	// ---- colours: icons -----------------------------------------------------

	readonly property color iconBase: dark ? "#dbdbdb" : "#3a3a3a"
	readonly property color iconMuted: dark ? "#808080" : "#808080"
	readonly property color iconFaint: dark ? "#5c5c5c" : "#aeaeae"
	readonly property color iconAccent: dark ? "#a2bcff" : "#3b5cf6"
	readonly property color iconContrast: dark ? "#fafafa" : "#fafafa"
	readonly property color iconInverse: dark ? "#161616" : "#ffffff"

	// ---- colours: borders ---------------------------------------------------

	readonly property color borderMuted: dark ? Qt.rgba(1,1,1,0.08) : Qt.rgba(0,0,0,0.08)
	readonly property color borderBase: dark ? Qt.rgba(1,1,1,0.10) : Qt.rgba(0,0,0,0.10)
	readonly property color borderStrong: dark ? Qt.rgba(1,1,1,0.20) : Qt.rgba(0,0,0,0.20)
	readonly property color borderFocus: dark ? "#a2bcff" : "#7698fd"
	readonly property color borderInverse: dark ? "#fafafa" : "#242424"

	// ---- colours: interaction ----------------------------------------------

	readonly property color hover: dark ? Qt.rgba(1,1,1,0.06) : Qt.rgba(0,0,0,0.04)
	readonly property color pressed: dark ? Qt.rgba(1,1,1,0.10) : Qt.rgba(0,0,0,0.08)
	readonly property color contrastHover: dark ? Qt.rgba(0,0,0,0.24) : Qt.rgba(1,1,1,0.12)
	readonly property color contrastPressed: dark ? Qt.rgba(0,0,0,0.40) : Qt.rgba(1,1,1,0.24)
	readonly property color selection: dark ? Qt.rgba(0.231,0.361,0.965,0.16) : Qt.rgba(0.231,0.361,0.965,0.12)
	readonly property color scrim: dark ? Qt.rgba(0,0,0,0.60) : Qt.rgba(0,0,0,0.40)

	// ---- colours: state -----------------------------------------------------

	readonly property color danger: dark ? "#f17471" : "#b82d35"
	readonly property color dangerBg: dark ? "#461516" : "#fceceb"
	readonly property color dangerBorder: dark ? "#97252b" : "#f2bbb7"
	readonly property color info: dark ? "#7698fd" : "#3250df"
	readonly property color infoBg: dark ? "#021945" : "#ecf1fe"
	readonly property color infoBorder: dark ? "#2c47c8" : "#c3d4fd"
	readonly property color success: dark ? "#6bd586" : "#198b43"
	readonly property color successBg: dark ? "#14361d" : "#e7f9ea"
	readonly property color successBorder: dark ? "#1d783c" : "#b8e9c1"
	readonly property color warning: dark ? "#f2cf76" : "#cb9f34"
	readonly property color warningBg: dark ? "#4b4025" : "#fefaec"
	readonly property color warningBorder: dark ? "#ac8833" : "#f7e5b5"

	// ---- elevation ----------------------------------------------------------

	readonly property color shadow: dark ? Qt.rgba(0,0,0,0.80) : Qt.rgba(0,0,0,0.25)
	readonly property color shadowSoft: dark ? Qt.rgba(0,0,0,0.50) : Qt.rgba(0,0,0,0.15)

	// ---- radii (OpenCode numbers: xs 2, sm 4, md 6, lg 8, xl 10) --------------

	readonly property real radiusXs: 2
	readonly property real radiusSm: 4
	readonly property real radiusMd: 6
	readonly property real radiusLg: 8
	readonly property real radiusXl: 10
	// The capsule silhouette (island, toast, panel shell): one step past xl.
	readonly property real radiusShell: 14

	// ---- spacing (4 pt base) ------------------------------------------------

	readonly property real spaceHalf: 2
	readonly property real space1: 4
	readonly property real space1Half: 6
	readonly property real space2: 8
	readonly property real space2Half: 10
	readonly property real space3: 12
	readonly property real space4: 16
	readonly property real space5: 20
	readonly property real space6: 24
	readonly property real space8: 32
	readonly property real space12: 48

	// ---- type ---------------------------------------------------------------

	readonly property string fontUi: "Cantarell"
	readonly property string fontMono: "JetBrains Mono"
	readonly property string fontIcon: "0xProto Nerd Font Mono"

	readonly property int fontSizeCaption: 11
	readonly property int fontSizeBody: 12
	readonly property int fontSizeLabel: 13
	readonly property int fontSizeLarge: 14
	readonly property int fontSizeTitle: 16
	readonly property int fontSizeDisplay: 20
	readonly property int fontSizeHeadline: 22
	readonly property int fontSizeClock: 36
	readonly property int fontSizeClockHero: 84

	readonly property int fontWeightRegular: 400
	readonly property int fontWeightMedium: 500
	readonly property int fontWeightBold: 600

	// ---- metrics ------------------------------------------------------------

	readonly property int controlHeight: 32
	readonly property int controlHeightSmall: 26
	readonly property int iconButtonSize: 32
	readonly property int rowHeight: 44
	readonly property int rowHeightCompact: 36
	readonly property int navHeight: 32
	readonly property int headerHeight: 44
	readonly property int iconSize: 16
	readonly property int iconSizeLarge: 20

	// ---- motion -------------------------------------------------------------

	readonly property int motionFast: 90
	readonly property int motionControl: 140
	readonly property int motionOverlay: 180
	readonly property int motionSlow: 260
	readonly property int easeStandard: Easing.OutCubic
	readonly property int easeEmphasized: Easing.OutQuart
	readonly property int easeIn: Easing.InCubic
}
