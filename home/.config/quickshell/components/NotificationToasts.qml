import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Notification toasts in the top-right corner. Not focusable - they never take
// the keyboard away from the running application.
PanelWindow {
	id: toasts

	property var notifications: []
	signal dismissRequested(var notification)
	signal actionInvoked(var notification, var action)

	visible: notifications.length > 0

	anchors {
		top: true
		right: true
	}

	margins {
		top: Theme.space3
		right: Theme.space3
	}

	implicitWidth: 380
	implicitHeight: column.height

	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	focusable: false

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "quickshell-toasts"
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

	Column {
		id: column
		width: parent.width
		spacing: Theme.space2

		Repeater {
			model: toasts.notifications

			delegate: Rectangle {
				id: toast
				required property var modelData

				width: column.width
				height: toastContent.implicitHeight + Theme.space3 * 2
				radius: Theme.radiusLg
				color: Theme.layer1
				border.width: 1
				border.color: Theme.borderMuted

				Rectangle {
					id: toastShadowSource
					anchors.fill: parent
					radius: parent.radius
					color: Theme.layer1
					visible: false
				}

				MultiEffect {
					source: toastShadowSource
					anchors.fill: toastShadowSource
					shadowEnabled: true
					shadowColor: Theme.shadowSoft
					shadowBlur: 0.7
					shadowVerticalOffset: 6
				}

				MouseArea {
					id: hover
					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: toasts.dismissRequested(toast.modelData)
				}

				Timer {
					interval: toast.modelData.expireTimeout > 0 ? toast.modelData.expireTimeout : 5000
					running: !hover.containsMouse
					onTriggered: toasts.dismissRequested(toast.modelData)
				}

				Column {
					id: toastContent
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						margins: Theme.space3
					}
					spacing: Theme.space1Half

					Row {
						width: parent.width
						spacing: Theme.space2

						IconImage {
							anchors.verticalCenter: parent.verticalCenter
							implicitSize: 18
							source: toast.modelData.appIcon ? Quickshell.iconPath(toast.modelData.appIcon, true) : ""
						}

						Text {
							width: parent.width - 18 - Theme.space2
							anchors.verticalCenter: parent.verticalCenter
							text: toast.modelData.summary || ""
							color: Theme.textBase
							font.family: Theme.fontUi
							font.pixelSize: Theme.fontSizeLabel
							font.weight: Theme.fontWeightMedium
							elide: Text.ElideRight
						}
					}

					Text {
						width: parent.width
						text: toast.modelData.body || ""
						color: Theme.textMuted
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
						wrapMode: Text.Wrap
						visible: text.length > 0
					}

					Row {
						spacing: Theme.space1Half
						Repeater {
							model: toast.modelData.actions || []

							delegate: Button {
								required property var modelData

								text: modelData.text
								kind: "ghost"
								compact: true
								onClicked: toasts.actionInvoked(toast.modelData, modelData)
							}
						}
					}
				}
			}
		}
	}
}
