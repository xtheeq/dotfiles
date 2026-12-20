import QtQuick
import Quickshell
import "../components"

Popup {
	id: session
	cardWidth: 480
	cardHeight: 140

	readonly property var entries: [
		{ label: "Lock", glyph: "\uf023", action: "lock" },
		{ label: "Logout", glyph: "\uf08b", action: "logout" },
		{ label: "Suspend", glyph: "\uf186", action: "suspend" },
		{ label: "Hibernate", glyph: "\uf236", action: "hibernate" },
		{ label: "Reboot", glyph: "\uf021", action: "reboot" },
		{ label: "Shutdown", glyph: "\uf011", action: "shutdown" }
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

	// Focusable zero-size item that owns keyboard navigation.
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
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				session.run(session.entries[session.selectedIndex].action);
				event.accepted = true;
			}
		}
	}

	Item {
		width: session.innerWidth
		height: session.innerHeight

		Row {
			anchors.centerIn: parent
			spacing: 12

			Repeater {
				model: session.entries

				delegate: Rectangle {
					id: button
					required property int index
					required property var modelData

					width: 64
					height: 88
					radius: 12
					color: index === session.selectedIndex ? session.theme.buttonBg : "transparent"
					border.color: index === session.selectedIndex ? session.theme.accent : session.theme.border
					border.width: 1

					Text {
						id: icon
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.top: parent.top
						anchors.topMargin: 16
						text: button.modelData.glyph
						font.family: "0xProto Nerd Font Mono"
						font.pixelSize: 26
						color: session.theme.text
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.top: icon.bottom
						anchors.topMargin: 8
						width: parent.width
						horizontalAlignment: Text.AlignHCenter
						text: button.modelData.label
						color: session.theme.text
						font.pixelSize: 11
					}

					MouseArea {
						anchors.fill: parent
						hoverEnabled: true
						onEntered: session.selectedIndex = button.index
						onClicked: session.run(button.modelData.action)
					}
				}
			}
		}
	}
}
