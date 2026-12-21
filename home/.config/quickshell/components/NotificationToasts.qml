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

	implicitWidth: 340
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
				clip: true

				// Slide in from the screen edge.
				x: column.width
				NumberAnimation on x {
					from: column.width
					to: 0
					duration: 220
					easing.type: Easing.OutCubic
				}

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

				HoverHandler {
					id: hover
				}

				// Time left before the toast closes; hover pauses it.
				Rectangle {
					anchors.left: parent.left
					anchors.bottom: parent.bottom
					height: 2
					width: toast.width
					color: Theme.bgAccent
					opacity: 0.7

					NumberAnimation on width {
						id: drain
						from: toast.width
						to: 0
						duration: toast.modelData.expireTimeout > 0 ? toast.modelData.expireTimeout : 5000
						paused: hover.hovered
						running: true
					}

					onWidthChanged: if (width < 0.5) toasts.dismissRequested(toast.modelData)
				}

				Column {
					id: toastContent
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						margins: Theme.space3
					}
					spacing: Theme.space1

					Row {
						width: parent.width
						spacing: Theme.space1Half

						IconImage {
							anchors.verticalCenter: parent.verticalCenter
							implicitSize: 14
							source: toast.modelData.appIcon ? Quickshell.iconPath(toast.modelData.appIcon, true) : ""
						}

						Text {
							anchors.verticalCenter: parent.verticalCenter
							text: toast.modelData.appName || "Notification"
							font.family: Theme.fontUi
							font.pixelSize: Theme.fontSizeCaption
							font.weight: Theme.fontWeightMedium
							color: Theme.textMuted
						}

						Item { width: 1; height: 1 }

						IconButton {
							anchors.verticalCenter: parent.verticalCenter
							size: 18
							glyph: "\uf00d"
							label: "Dismiss"
							visible: hover.hovered
							onClicked: toasts.dismissRequested(toast.modelData)
						}
					}

					Text {
						width: parent.width
						text: toast.modelData.summary || ""
						color: Theme.textBase
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
						font.weight: Theme.fontWeightMedium
						wrapMode: Text.Wrap
						visible: text.length > 0
					}

					Text {
						width: parent.width
						text: toast.modelData.body || ""
						color: Theme.textMuted
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
						wrapMode: Text.Wrap
						maximumLineCount: 3
						elide: Text.ElideRight
						visible: text.length > 0
					}

					Row {
						spacing: Theme.space1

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
