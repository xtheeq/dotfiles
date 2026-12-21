import QtQuick
import Quickshell
import "../components"

Panel {
	id: session
	cardWidth: 360
	cardHeight: 248
	contentSpacing: Theme.space3

	readonly property var entries: [
		{ label: "Lock", glyph: "\uf023", action: "lock", danger: false },
		{ label: "Logout", glyph: "\uf08b", action: "logout", danger: false },
		{ label: "Suspend", glyph: "\uf186", action: "suspend", danger: false },
		{ label: "Hibernate", glyph: "\uf236", action: "hibernate", danger: false },
		{ label: "Reboot", glyph: "\uf021", action: "reboot", danger: true },
		{ label: "Shutdown", glyph: "\uf011", action: "shutdown", danger: true }
	]

	property int selectedIndex: 0
	signal lockRequested()

	onOpenChanged: if (open) selectedIndex = 0

	function run(action) {
		if (action === "lock") session.lockRequested()
		else if (action === "logout") Quickshell.execDetached(["mmsg", "dispatch", "quit"])
		else if (action === "suspend") Quickshell.execDetached(["systemctl", "suspend"])
		else if (action === "hibernate") Quickshell.execDetached(["systemctl", "hibernate"])
		else if (action === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
		else if (action === "shutdown") Quickshell.execDetached(["systemctl", "poweroff"])
		session.open = false
	}

	Item {
		id: keyHandler
		width: 0
		height: 0
		focus: session.open

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Left) {
				session.selectedIndex = Math.max(0, session.selectedIndex - 1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Right) {
				session.selectedIndex = Math.min(session.entries.length - 1, session.selectedIndex + 1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Up) {
				session.selectedIndex = Math.max(0, session.selectedIndex - 2);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				session.selectedIndex = Math.min(session.entries.length - 1, session.selectedIndex + 2);
				event.accepted = true;
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				session.run(session.entries[session.selectedIndex].action);
				event.accepted = true;
			}
		}
	}

	PanelHeader {
		width: session.innerWidth
		title: "Session"
		subtitle: "Power and lock"
	}

	Grid {
		id: grid
		width: session.innerWidth
		columns: 2
		spacing: Theme.space1Half

		Repeater {
			model: session.entries

			delegate: Rectangle {
				id: button
				required property int index
				required property var modelData

				width: (grid.width - grid.spacing) / 2
				height: 38
				radius: Theme.radiusMd
				color: index === session.selectedIndex ? Theme.selection : hover.containsMouse ? Theme.hover : "transparent"
				border.width: index === session.selectedIndex ? 1 : 0
				border.color: Theme.borderFocus

				Row {
					anchors.left: parent.left
					anchors.leftMargin: Theme.space2Half
					anchors.verticalCenter: parent.verticalCenter
					spacing: Theme.space2

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: button.modelData.glyph
						font.family: Theme.fontIcon
						font.pixelSize: Theme.fontSizeBody
						color: button.modelData.danger ? Theme.danger : Theme.iconMuted
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: button.modelData.label
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
						color: Theme.textBase
					}
				}

				MouseArea {
					id: hover
					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onEntered: session.selectedIndex = button.index
					onClicked: session.run(button.modelData.action)
				}
			}
		}
	}

	Row {
		width: session.innerWidth
		spacing: Theme.space1Half

		Keycap { label: "←→" }
		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: "select"
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textFaint
		}
		Keycap { label: "↵" }
		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: "confirm"
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textFaint
		}
	}
}
