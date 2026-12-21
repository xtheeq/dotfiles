import QtQuick
import Quickshell.Services.Pam
import "../components"

// The lock screen UI. Also usable inside a FloatingWindow for testing.
Rectangle {
	id: root

	color: Theme.bgBase
	gradient: Gradient {
		GradientStop { position: 0.0; color: Theme.bgBase }
		GradientStop { position: 1.0; color: Theme.bgDeep }
	}

	property string currentText: ""
	property bool unlockInProgress: false
	property bool showFailure: false
	property var now: new Date()

	signal unlocked()

	onShowFailureChanged: if (showFailure) shake.restart()

	function tryUnlock() {
		if (currentText === "" || unlockInProgress) return
		unlockInProgress = true
		pam.start()
	}

	Timer {
		interval: 1000
		repeat: true
		running: true
		onTriggered: root.now = new Date()
	}

	PamContext {
		id: pam

		configDirectory: "pam"
		config: "password.conf"

		onPamMessage: {
			if (this.responseRequired) this.respond(root.currentText);
		}

		onCompleted: result => {
			if (result == PamResult.Success) {
				root.unlocked();
			} else {
				root.currentText = "";
				root.showFailure = true;
			}
			root.unlockInProgress = false;
		}
	}

	// ---- clock --------------------------------------------------------------

	Column {
		id: clock

		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: parent.top
		anchors.topMargin: parent.height * 0.22
		spacing: Theme.space2

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: {
				const h = root.now.getHours().toString().padStart(2, "0")
				const m = root.now.getMinutes().toString().padStart(2, "0")
				return h + ":" + m
			}
			color: Theme.textBase
			font.family: Theme.fontMono
			font.weight: Font.Light
			font.pixelSize: Theme.fontSizeClockHero
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
			color: Theme.textMuted
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeTitle
		}
	}

	// ---- password entry -----------------------------------------------------

	Column {
		id: entry

		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: clock.bottom
		anchors.topMargin: 64
		spacing: Theme.space3

		transform: Translate { id: entryShift }

		SequentialAnimation {
			id: shake

			NumberAnimation { target: entryShift; property: "x"; to: -7; duration: 45 }
			NumberAnimation { target: entryShift; property: "x"; to: 7; duration: 55 }
			NumberAnimation { target: entryShift; property: "x"; to: -4; duration: 45 }
			NumberAnimation { target: entryShift; property: "x"; to: 4; duration: 55 }
			NumberAnimation { target: entryShift; property: "x"; to: 0; duration: 45 }
		}

		Rectangle {
			anchors.horizontalCenter: parent.horizontalCenter
			width: 340
			height: Theme.rowHeight
			radius: Theme.radiusMd
			color: Theme.layer1
			border.color: password.activeFocus ? Theme.borderFocus : Theme.borderBase
			border.width: password.activeFocus ? 2 : 1

			Behavior on border.color {
				ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
			}

			Text {
				id: lockGlyph
				anchors.left: parent.left
				anchors.leftMargin: Theme.space3
				anchors.verticalCenter: parent.verticalCenter
				text: "\uf023"
				font.family: Theme.fontIcon
				font.pixelSize: Theme.fontSizeBody
				color: root.showFailure ? Theme.danger : Theme.iconMuted
			}

			TextInput {
				id: password

				anchors.left: lockGlyph.right
				anchors.leftMargin: Theme.space2Half
				anchors.right: parent.right
				anchors.rightMargin: Theme.space3
				anchors.verticalCenter: parent.verticalCenter

				focus: true
				enabled: !root.unlockInProgress
				echoMode: TextInput.Password
				passwordCharacter: "•"
				inputMethodHints: Qt.ImhSensitiveData
				color: Theme.textBase
				font.family: Theme.fontMono
				font.pixelSize: Theme.fontSizeLarge
				selectionColor: Theme.bgAccent
				selectedTextColor: Theme.onAccent

				onTextChanged: {
					root.showFailure = false;
					root.currentText = text;
				}

				onAccepted: root.tryUnlock()

				// Keep in sync with the shared state (relevant with multiple surfaces).
				Connections {
					target: root
					function onCurrentTextChanged() {
						if (password.text !== root.currentText) password.text = root.currentText;
					}
				}
			}

			Text {
				anchors.fill: parent
				anchors.leftMargin: Theme.space3 + lockGlyph.width + Theme.space2Half
				verticalAlignment: Text.AlignVCenter
				visible: password.text.length === 0
				text: root.unlockInProgress ? "Unlocking…" : "Password"
				color: Theme.textFaint
				font.family: Theme.fontMono
				font.pixelSize: Theme.fontSizeLarge
			}
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			visible: root.showFailure
			text: "Incorrect password"
			color: Theme.danger
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeLabel
		}
	}

	Text {
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.bottom: parent.bottom
		anchors.bottomMargin: Theme.space12
		text: "Enter to unlock"
		color: Theme.textFaint
		font.family: Theme.fontUi
		font.pixelSize: Theme.fontSizeBody
	}
}
