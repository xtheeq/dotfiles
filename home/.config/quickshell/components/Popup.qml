import QtQuick
import Quickshell
import Quickshell.Wayland

// Shared base for the shell's menu panels: a fullscreen dim overlay with a
// centered card. Children declared on a Popup go into the card's Column.
PanelWindow {
	id: popup

	property bool open: false
	property var theme: ({
		bg: "#1a1b26",
		card: "#1e1e2e",
		inputBg: "#11111b",
		border: "#414868",
		text: "#c0caf5",
		dim: "#7f849c",
		accent: "#7aa2f7",
		buttonBg: "#313244"
	})
	property int cardWidth: 560
	property int cardHeight: 420
	readonly property int innerWidth: card.width - 28
	readonly property int innerHeight: card.height - 28
	default property alias content: cardColumn.data

	visible: open

	anchors {
		top: true
		left: true
		bottom: true
		right: true
	}

	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	focusable: true

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "quickshell-popup"
	WlrLayershell.keyboardFocus: popup.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	contentItem {
		focus: true

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Escape) {
				popup.open = false;
				event.accepted = true;
			}
		}
	}

	// Click on the dimmed backdrop to close.
	MouseArea {
		anchors.fill: parent
		onClicked: popup.open = false
	}

	Rectangle {
		id: card
		anchors.centerIn: parent
		width: Math.min(parent.width - 80, popup.cardWidth)
		height: Math.min(parent.height - 120, popup.cardHeight)

		color: popup.theme.card
		radius: 14
		border.color: popup.theme.border
		border.width: 1

		// Swallow clicks so they don't reach the backdrop.
		MouseArea {
			anchors.fill: parent
		}

		Column {
			id: cardColumn
			anchors.fill: parent
			anchors.margins: 14
			spacing: 10
		}
	}
}
