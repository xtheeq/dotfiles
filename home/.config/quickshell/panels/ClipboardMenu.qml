import QtQuick
import Quickshell
import Quickshell.Io
import "../components"

Popup {
	id: clipboard
	cardWidth: 520
	cardHeight: 420

	property var items: []

	onOpenChanged: {
		if (open) {
			list.currentIndex = 0;
			clipListProc.running = true;
			list.forceActiveFocus();
		}
	}

	Process {
		id: clipListProc
		command: ["cliphist", "list"]

		stdout: StdioCollector {
			id: clipListOut
			onStreamFinished: clipboard.items = clipListOut.text.split("\n").filter(l => l.length > 0)
		}
	}

	function preview(line) {
		const i = line.indexOf("\t")
		return i >= 0 ? line.substring(i + 1) : line
	}

	function shellQuote(s) {
		return "'" + s.replace(/'/g, "'\\''") + "'"
	}

	function copy(line) {
		Quickshell.execDetached(["sh", "-c", "printf '%s\\n' " + shellQuote(line) + " | cliphist decode | wl-copy"])
		clipboard.open = false
	}

	Text {
		text: "Clipboard"
		color: clipboard.theme.dim
		font.pixelSize: 13
	}

	ListView {
		id: list
		width: clipboard.innerWidth
		height: clipboard.innerHeight - 30

		model: clipboard.items
		clip: true
		spacing: 2

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Up) {
				list.currentIndex = Math.max(0, list.currentIndex - 1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				if (list.currentIndex >= 0) clipboard.copy(clipboard.items[list.currentIndex]);
				event.accepted = true;
			}
		}

		delegate: Rectangle {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: 36
			radius: 8
			color: index === list.currentIndex ? clipboard.theme.buttonBg : "transparent"

			Text {
				anchors.left: parent.left
				anchors.leftMargin: 12
				anchors.right: parent.right
				anchors.rightMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				text: clipboard.preview(entry.modelData)
				elide: Text.ElideRight
				color: clipboard.theme.text
				font.pixelSize: 14
			}

			MouseArea {
				anchors.fill: parent
				hoverEnabled: true
				onEntered: list.currentIndex = entry.index
				onClicked: clipboard.copy(entry.modelData)
			}
		}
	}
}
