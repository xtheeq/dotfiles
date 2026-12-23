import QtQuick
import Quickshell
import "../components"

Popup {
	id: center
	cardWidth: 460
	cardHeight: 520

	property var notifications: []
	property bool dnd: false
	signal dismissRequested(var notification)
	signal clearRequested()
	signal actionInvoked(var notification, var action)
	signal dndToggled()

	onOpenChanged: if (open) list.forceActiveFocus()

	// Hide the FDO "default" action and any other action without a label,
	// which would otherwise render as an empty button.
	function visibleActions(actions) {
		return (actions || []).filter(a => a.identifier !== "default" && a.text && a.text.trim().length > 0)
	}

	Row {
		width: center.innerWidth
		height: 30
		spacing: 8

		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: "Notifications"
			color: center.theme.text
			font.pixelSize: 15
			font.bold: true
		}

		Item { width: 1; height: 1 }

		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 60
			height: 26
			radius: 13
			color: center.dnd ? center.theme.accent : center.theme.buttonBg

			Text {
				anchors.centerIn: parent
				text: "DND"
				color: center.dnd ? "#11111b" : center.theme.text
				font.pixelSize: 11
			}

			MouseArea {
				anchors.fill: parent
				onClicked: center.dndToggled()
			}
		}

		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 70
			height: 26
			radius: 13
			color: center.theme.buttonBg

			Text {
				anchors.centerIn: parent
				text: "Clear all"
				color: center.theme.text
				font.pixelSize: 11
			}

			MouseArea {
				anchors.fill: parent
				onClicked: center.clearRequested()
			}
		}
	}

	ListView {
		id: list
		width: center.innerWidth
		height: center.innerHeight - 40
		model: center.notifications
		clip: true
		spacing: 6

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Up) {
				list.currentIndex = Math.max(0, list.currentIndex - 1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1);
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
			height: content.implicitHeight + 20
			radius: 10
			color: center.theme.buttonBg
			border.color: index === list.currentIndex ? center.theme.accent : center.theme.border
			border.width: 1

			Column {
				id: content
				anchors {
					left: parent.left
					right: parent.right
					top: parent.top
					margins: 10
				}
				spacing: 4

				Row {
					width: parent.width

					Text {
						width: parent.width - 40
						text: (entry.modelData.appName || "Notification") + " · " + (entry.modelData.summary || "")
						color: center.theme.text
						font.pixelSize: 13
						font.bold: true
						elide: Text.ElideRight
					}

					Rectangle {
						width: 30
						height: 20
						radius: 6
						color: "transparent"

						Text {
							anchors.centerIn: parent
							text: "✕"
							color: center.theme.dim
							font.pixelSize: 12
						}

						MouseArea {
							anchors.fill: parent
							onClicked: {
								const target = center
								const n = entry.modelData
								Qt.callLater(() => target.dismissRequested(n))
							}
						}
					}
				}

				Text {
					width: parent.width
					text: entry.modelData.body || ""
					color: center.theme.dim
					font.pixelSize: 12
					wrapMode: Text.Wrap
					visible: text.length > 0
				}

				Row {
					spacing: 6
					Repeater {
						model: center.visibleActions(entry.modelData.actions)

						delegate: Rectangle {
							id: actionButton
							required property var modelData

							width: actionLabel.implicitWidth + 18
							height: 24
							radius: 6
							color: center.theme.inputBg

							Text {
								id: actionLabel
								anchors.centerIn: parent
								text: actionButton.modelData.text
								color: center.theme.accent
								font.pixelSize: 11
							}

							MouseArea {
								anchors.fill: parent
								onClicked: {
									const target = center
									const n = entry.modelData
									const a = actionButton.modelData
									Qt.callLater(() => target.actionInvoked(n, a))
								}
							}
						}
					}
				}
			}
		}

		Text {
			anchors.centerIn: parent
			visible: center.notifications.length === 0
			text: "No notifications"
			color: center.theme.dim
			font.pixelSize: 14
		}
	}
}
