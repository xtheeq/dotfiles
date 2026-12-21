import QtQuick
import Quickshell.Services.Pam

// The lock screen UI. Also usable inside a FloatingWindow for testing.
Rectangle {
	id: root

	color: "#1a1b26"

	property string currentText: ""
	property bool unlockInProgress: false
	property bool showFailure: false
	property var now: new Date()

	signal unlocked()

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
		spacing: 8

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: {
				const hours = root.now.getHours()
				const h = (hours % 12 || 12).toString().padStart(2, "0")
				const m = root.now.getMinutes().toString().padStart(2, "0")
				const ap = hours < 12 ? "AM" : "PM"
				return h + ":" + m + " " + ap
			}
			color: "#c0caf5"
			font.family: "JetBrains Mono"
			font.weight: Font.Light
			font.pixelSize: 84
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
			color: "#7f849c"
			font.family: "JetBrains Mono"
			font.pixelSize: 16
		}
	}

	// ---- password entry -----------------------------------------------------

	Column {
		id: entry

		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: clock.bottom
		anchors.topMargin: 64
		spacing: 12

		Rectangle {
			anchors.horizontalCenter: parent.horizontalCenter
			width: 340
			height: 46
			radius: 12
			color: "#24283b"
			border.color: password.activeFocus ? "#7aa2f7" : "#414868"
			border.width: 1

			Text {
				id: lockGlyph
				anchors.left: parent.left
				anchors.leftMargin: 14
				anchors.verticalCenter: parent.verticalCenter
				text: "\uf023"
				font.family: "0xProto Nerd Font Mono"
				font.pixelSize: 14
				color: root.showFailure ? "#f7768e" : "#7f849c"
			}

			TextInput {
				id: password

				anchors.left: lockGlyph.right
				anchors.leftMargin: 10
				anchors.right: parent.right
				anchors.rightMargin: 14
				anchors.verticalCenter: parent.verticalCenter

				focus: true
				enabled: !root.unlockInProgress
				echoMode: TextInput.Password
				passwordCharacter: "•"
				inputMethodHints: Qt.ImhSensitiveData
				color: "#c0caf5"
				font.family: "JetBrains Mono"
				font.pixelSize: 15
				selectionColor: "#7aa2f7"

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
				anchors.leftMargin: 14 + lockGlyph.width + 10
				verticalAlignment: Text.AlignVCenter
				visible: password.text.length === 0
				text: root.unlockInProgress ? "Unlocking…" : "Password"
				color: "#7f849c"
				font.family: "JetBrains Mono"
				font.pixelSize: 15
			}
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			visible: root.showFailure
			text: "Incorrect password"
			color: "#f7768e"
			font.family: "JetBrains Mono"
			font.pixelSize: 13
		}
	}

	Text {
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 48
		text: "Enter to unlock"
		color: "#414868"
		font.family: "JetBrains Mono"
		font.pixelSize: 12
	}
}
