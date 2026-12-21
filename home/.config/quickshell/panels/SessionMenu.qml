import QtQuick
import Quickshell
import "../components"

Panel {
	id: session
	cardWidth: 500
	cardHeight: 190
	contentSpacing: Theme.space4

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
			spacing: Theme.space3

			Repeater {
				model: session.entries

				delegate: Rectangle {
					id: button
					required property int index
					required property var modelData

					width: 64
					height: 88
					radius: Theme.radiusLg
					color: index === session.selectedIndex ? Theme.selection : hover.containsMouse ? Theme.hover : "transparent"
					border.width: index === session.selectedIndex ? 1 : 0
					border.color: Theme.borderFocus

					Text {
						id: glyph
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.top: parent.top
						anchors.topMargin: Theme.space4
						text: button.modelData.glyph
						font.family: Theme.fontIcon
						font.pixelSize: 24
						color: button.index === session.selectedIndex ? Theme.textBase : Theme.textMuted
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.top: glyph.bottom
						anchors.topMargin: Theme.space2
						width: parent.width
						horizontalAlignment: Text.AlignHCenter
						text: button.modelData.label
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
						color: button.index === session.selectedIndex ? Theme.textBase : Theme.textMuted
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
	}

	Text {
		width: session.innerWidth
		horizontalAlignment: Text.AlignHCenter
		text: "←→ select · ↵ confirm · esc close"
		font.family: Theme.fontUi
		font.pixelSize: Theme.fontSizeCaption
		color: Theme.textFaint
	}
}
