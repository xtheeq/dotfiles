import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Shared base for the shell's overlays: scrim, a floating popover surface with
// elevation and open/close motion, and a padded column for the panel content.
PanelWindow {
	id: panel

	property bool open: false
	property int cardWidth: 380
	property int cardHeight: 520
	property int padding: Theme.space4
	property int contentSpacing: Theme.space3

	readonly property int innerWidth: card.width - padding * 2
	readonly property int innerHeight: card.height - padding * 2

	default property alias content: contentColumn.data

	visible: open || card.opacity > 0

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
	WlrLayershell.namespace: "quickshell-panel"
	WlrLayershell.keyboardFocus: panel.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	contentItem {
		focus: panel.open

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Escape) {
				panel.open = false;
				event.accepted = true;
			}
		}
	}

	Rectangle {
		id: scrim
		anchors.fill: parent
		color: Theme.scrim
		opacity: panel.open ? 1 : 0

		Behavior on opacity {
			NumberAnimation { duration: Theme.motionControl; easing.type: Theme.easeStandard }
		}

		MouseArea {
			anchors.fill: parent
			onClicked: panel.open = false
		}
	}

	// Elevation: the card's silhouette, blurred into a shadow behind it.
	Rectangle {
		id: shadowSource
		anchors.fill: card
		radius: card.radius
		color: Theme.layer1
		visible: false
	}

	MultiEffect {
		source: shadowSource
		anchors.fill: shadowSource
		shadowEnabled: true
		shadowColor: Theme.shadow
		shadowBlur: 0.85
		shadowVerticalOffset: 10
	}

	Rectangle {
		id: card
		anchors.centerIn: parent
		width: Math.min(parent.width - 80, panel.cardWidth)
		height: Math.min(parent.height - 120, panel.cardHeight)
		radius: Theme.radiusXl
		color: Theme.layer1
		border.width: 1
		border.color: Theme.borderMuted
		clip: true

		opacity: panel.open ? 1 : 0
		scale: panel.open ? 1 : 0.97
		transformOrigin: Item.Center

		Behavior on opacity {
			NumberAnimation { duration: Theme.motionControl; easing.type: Theme.easeStandard }
		}
		Behavior on scale {
			NumberAnimation { duration: Theme.motionOverlay; easing.type: Theme.easeEmphasized }
		}

		// Swallow clicks so they don't reach the scrim.
		MouseArea {
			anchors.fill: parent
		}

		Column {
			id: contentColumn
			anchors.fill: parent
			anchors.margins: panel.padding
			spacing: panel.contentSpacing
		}
	}
}
