import QtQuick
import Quickshell
import Quickshell.Widgets
import "../components"

Panel {
	id: center
	cardWidth: 420
	cardHeight: 540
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
		subtitle: center.notifications.length > 0
			? center.notifications.length + (center.notifications.length === 1 ? " waiting" : " waiting")
			: "All caught up"

		Button {
			anchors.verticalCenter: parent.verticalCenter
			text: "Clear"
			kind: "ghost"
			compact: true
			enabled: center.notifications.length > 0
			onClicked: center.clearRequested()
		}
	}

	ToggleRow {
		width: center.innerWidth
		label: "Do not disturb"
		detail: center.dnd ? "On" : "Off"
		checked: center.dnd
		onToggled: center.dndToggled()
	}

	Rectangle {
		width: center.innerWidth
		height: 1
		color: Theme.borderMuted
	}

	ListView {
		id: list
		width: center.innerWidth
		height: center.innerHeight - header.height - 36 - 1 - center.contentSpacing * 3

		model: center.notifications
		clip: true
		spacing: Theme.space1
		boundsBehavior: Flickable.StopAtBounds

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
			radius: Theme.radiusMd
			color: hover.hovered || index === list.currentIndex ? Theme.hover : "transparent"

			HoverHandler {
				id: hover
			}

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
					spacing: Theme.space1Half

					IconImage {
						anchors.verticalCenter: parent.verticalCenter
						implicitSize: 14
						source: entry.modelData.appIcon ? Quickshell.iconPath(entry.modelData.appIcon, true) : ""
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: entry.modelData.appName || "Notification"
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
						font.weight: Theme.fontWeightMedium
						color: Theme.textMuted
					}

					Item { width: 1; height: 1 }

					IconButton {
						anchors.verticalCenter: parent.verticalCenter
						glyph: "\uf00d"
						label: "Dismiss"
						size: 20
						visible: hover.hovered || entry.index === list.currentIndex
						onClicked: center.dismissRequested(entry.modelData)
					}
				}

				Text {
					width: parent.width
					text: entry.modelData.summary || ""
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeLabel
					font.weight: Theme.fontWeightMedium
					color: Theme.textBase
					wrapMode: Text.Wrap
					visible: text.length > 0
				}

				Text {
					width: parent.width
					text: entry.modelData.body || ""
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeBody
					color: Theme.textMuted
					wrapMode: Text.Wrap
					maximumLineCount: 3
					elide: Text.ElideRight
					visible: text.length > 0
				}

				Row {
					spacing: Theme.space1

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
			message: "You're all caught up. Notifications will show up here."
			visible: center.notifications.length === 0
		}
	}
}
