import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Notification toasts in the top-right corner. Not focusable - they never take
// the keyboard away from the running application.
PanelWindow {
	id: toasts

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
	property var notifications: []
	signal dismissRequested(var notification)
	signal actionInvoked(var notification, var action)

	visible: notifications.length > 0

	// The spec's "default" action belongs to clicking the notification body,
	// and senders like OpenCode/rune-notify send it with an empty label. Drop
	// it and any other label-less action so no blank button is rendered.
	function visibleActions(actions) {
		return (actions || []).filter(a => a.identifier !== "default" && a.text && a.text.trim().length > 0)
	}

	anchors {
		top: true
		right: true
	}

	margins {
		top: 10
		right: 10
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
		spacing: 8

		Repeater {
			model: toasts.notifications

			delegate: Rectangle {
				id: toast
				required property var modelData

				width: column.width
				height: toastContent.implicitHeight + 24
				radius: 12
				color: toasts.theme.card
				border.color: toasts.theme.border
				border.width: 1

				MouseArea {
					id: hover
					anchors.fill: parent
					hoverEnabled: true
					onClicked: {
						const target = toasts
						const n = toast.modelData
						Qt.callLater(() => target.dismissRequested(n))
					}
				}

				Timer {
					interval: toast.modelData.expireTimeout > 0 ? toast.modelData.expireTimeout : 5000
					running: !hover.containsMouse
					// Dismissing removes this delegate from the Repeater's model, which
					// destroys this Timer while it is still executing. Defer instead,
					// capturing the target so the closure does not depend on this
					// delegate's context after it is gone.
					onTriggered: {
						const target = toasts
						const n = toast.modelData
						Qt.callLater(() => target.dismissRequested(n))
					}
				}

				Column {
					id: toastContent
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						margins: 12
					}
					spacing: 6

					Row {
						width: parent.width
						spacing: 8

						IconImage {
							width: 20
							height: 20
							source: toast.modelData.appIcon ? Quickshell.iconPath(toast.modelData.appIcon, true) : ""
						}

						Text {
							width: parent.width - 28
							text: toast.modelData.summary || ""
							color: toasts.theme.text
							font.pixelSize: 13
							font.bold: true
							elide: Text.ElideRight
						}
					}

					Text {
						width: parent.width
						text: toast.modelData.body || ""
						color: toasts.theme.dim
						font.pixelSize: 12
						wrapMode: Text.Wrap
						visible: text.length > 0
					}

					Row {
						spacing: 6
						Repeater {
							model: toasts.visibleActions(toast.modelData.actions)

							delegate: Rectangle {
								id: actionButton
								required property var modelData

								width: actionLabel.implicitWidth + 18
								height: 26
								radius: 6
								color: toasts.theme.buttonBg

								Text {
									id: actionLabel
									anchors.centerIn: parent
									text: actionButton.modelData.text
									color: toasts.theme.accent
									font.pixelSize: 11
								}

								MouseArea {
									anchors.fill: parent
									onClicked: {
										const target = toasts
										const n = toast.modelData
										const a = actionButton.modelData
										Qt.callLater(() => target.actionInvoked(n, a))
									}
								}
							}
						}
					}
				}
			}
		}
	}
}
