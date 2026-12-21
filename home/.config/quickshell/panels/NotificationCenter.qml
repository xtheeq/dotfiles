import QtQuick
import Quickshell
import Quickshell.Widgets
import "../components"

Panel {
	id: center
	cardWidth: 460
	cardHeight: 520
	contentSpacing: Theme.space3

	property var notifications: []
	property bool dnd: false
	signal dismissRequested(var notification)
	signal clearRequested()
	signal actionInvoked(var notification, var action)
	signal dndToggled()

	onOpenChanged: if (open) list.forceActiveFocus()

	PanelHeader {
		id: header
		width: center.innerWidth
		title: "Notifications"
		subtitle: center.notifications.length > 0 ? center.notifications.length + " waiting" : ""

		Row {
			anchors.verticalCenter: parent.verticalCenter
			spacing: Theme.space2

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: "Do not disturb"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textMuted
			}

			Switch {
				anchors.verticalCenter: parent.verticalCenter
				checked: center.dnd
				label: "Do not disturb"
				onToggled: center.dndToggled()
			}
		}

		Button {
			anchors.verticalCenter: parent.verticalCenter
			text: "Clear all"
			kind: "ghost"
			compact: true
			enabled: center.notifications.length > 0
			onClicked: center.clearRequested()
		}
	}

	ListView {
		id: list
		width: center.innerWidth
		height: center.innerHeight - header.height - center.contentSpacing

		model: center.notifications
		clip: true
		spacing: Theme.space2

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Up) {
				list.currentIndex = Math.max(0, list.currentIndex - 1);
				list.positionViewAtIndex(list.currentIndex, ListView.Contain);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1);
				list.positionViewAtIndex(list.currentIndex, ListView.Contain);
				event.accepted = true;
			} else if (event.key === Qt.Key_Delete) {
				if (list.currentIndex >= 0) center.dismissRequested(center.notifications[list.currentIndex]);
				event.accepted = true;
			}
		}

		delegate: Rectangle {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: content.implicitHeight + Theme.space2 * 2
			radius: Theme.radiusLg
			color: Theme.layer1
			border.width: 1
			border.color: index === list.currentIndex ? Theme.borderFocus : Theme.borderMuted

			Column {
				id: content
				anchors {
					left: parent.left
					right: parent.right
					top: parent.top
					margins: Theme.space2
				}
				spacing: Theme.space1

				Row {
					width: parent.width
					spacing: Theme.space2

					IconImage {
						anchors.verticalCenter: parent.verticalCenter
						implicitSize: 16
						source: entry.modelData.appIcon ? Quickshell.iconPath(entry.modelData.appIcon, true) : ""
					}

					Text {
						width: parent.width - 16 - closeButton.width - Theme.space2 * 2
						anchors.verticalCenter: parent.verticalCenter
						text: (entry.modelData.appName || "Notification") + (entry.modelData.summary ? " · " + entry.modelData.summary : "")
						color: Theme.textBase
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeLabel
						font.weight: Theme.fontWeightMedium
						elide: Text.ElideRight
					}

					IconButton {
						id: closeButton
						glyph: "\uf00d"
						label: "Dismiss notification"
						size: 20
						onClicked: center.dismissRequested(entry.modelData)
					}
				}

				Text {
					width: parent.width
					text: entry.modelData.body || ""
					color: Theme.textMuted
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeBody
					wrapMode: Text.Wrap
					visible: text.length > 0
				}

				Row {
					spacing: Theme.space1Half
					Repeater {
						model: entry.modelData.actions || []

						delegate: Button {
							required property var modelData

							text: modelData.text
							kind: "ghost"
							compact: true
							onClicked: center.actionInvoked(entry.modelData, modelData)
						}
					}
				}
			}
		}

		EmptyState {
			anchors.centerIn: parent
			width: list.width
			glyph: "\uf0f3"
			message: "No notifications"
			visible: center.notifications.length === 0
		}
	}
}
