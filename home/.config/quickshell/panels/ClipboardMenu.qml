import QtQuick
import Quickshell
import Quickshell.Io
import "../components"

Panel {
	id: clipboard
	cardWidth: 520
	cardHeight: 460
	contentSpacing: Theme.space3

	property var items: []

	readonly property var filtered: {
		const query = search.text.trim().toLowerCase()
		if (query.length === 0) return items
		return items.filter(line => preview(line).toLowerCase().includes(query))
	}

	onOpenChanged: {
		if (open) {
			search.text = "";
			list.currentIndex = 0;
			clipListProc.running = true;
			search.takeFocus();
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

	function move(delta) {
		if (filtered.length === 0) return
		list.currentIndex = (list.currentIndex + delta + filtered.length) % filtered.length
		list.positionViewAtIndex(list.currentIndex, ListView.Contain)
	}

	TextField {
		id: search
		width: clipboard.innerWidth
		placeholder: "Filter clipboard…"
		leadingGlyph: "\uf0ea"
		clearOnEscape: true

		onTextChanged: list.currentIndex = 0

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Up) {
				clipboard.move(-1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				clipboard.move(1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				if (list.currentIndex >= 0) clipboard.copy(clipboard.filtered[list.currentIndex]);
				event.accepted = true;
			}
		}
	}

	ListView {
		id: list
		width: clipboard.innerWidth
		height: clipboard.innerHeight - search.height - hints.height - clipboard.contentSpacing * 2

		model: clipboard.filtered
		clip: true
		spacing: 2

		delegate: ListRow {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: Theme.rowHeightCompact
			selected: index === list.currentIndex

			Text {
				anchors.fill: parent
				verticalAlignment: Text.AlignVCenter
				text: clipboard.preview(entry.modelData)
				elide: Text.ElideRight
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeLabel
				color: entry.index === list.currentIndex ? Theme.textBase : Theme.textMuted
			}

			MouseArea {
				anchors.fill: parent
				hoverEnabled: true
				cursorShape: Qt.PointingHandCursor
				onEntered: list.currentIndex = entry.index
				onClicked: clipboard.copy(entry.modelData)
			}
		}

		EmptyState {
			anchors.centerIn: parent
			width: list.width
			glyph: "\uf0ea"
			message: clipboard.items.length === 0 ? "Clipboard history is empty" : "Nothing matches that filter"
			visible: clipboard.filtered.length === 0
		}
	}

	Row {
		id: hints
		spacing: Theme.space3

		Text {
			text: "↑↓ navigate · ↵ copy · esc close"
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textFaint
		}
	}
}
