import QtQuick
import Quickshell
import Quickshell.Widgets
import "../components"

Panel {
	id: launcher
	cardWidth: 560
	cardHeight: 460
	contentSpacing: Theme.space3

	readonly property var apps: DesktopEntries.applications.values

	readonly property var results: {
		const query = search.text.trim().toLowerCase()
		const all = launcher.apps
		if (query.length === 0) return all

		const scored = []
		for (let i = 0; i < all.length; i++) {
			const app = all[i]
			const name = (app.name || "").toLowerCase()
			const keywords = app.keywords || []

			let score = -1
			if (name === query) score = 0
			else if (name.startsWith(query)) score = 1
			else if (name.includes(query)) score = 2
			else if (keywords.some(k => k.toLowerCase().includes(query))) score = 3

			if (score >= 0) scored.push({ app, score })
		}

		scored.sort((a, b) => a.score - b.score || a.app.name.localeCompare(b.app.name))
		return scored.map(s => s.app)
	}

	property int selectedIndex: 0

	onOpenChanged: {
		if (open) {
			search.text = "";
			selectedIndex = 0;
			search.takeFocus();
		}
	}

	function move(delta) {
		if (results.length === 0) return
		selectedIndex = (selectedIndex + delta + results.length) % results.length
		list.positionViewAtIndex(selectedIndex, ListView.Contain)
	}

	function launch(index) {
		const entry = results[index]
		if (!entry) return
		if (entry.runInTerminal) {
			const context = { command: ["foot", "-e"].concat(entry.command) }
			if (entry.workingDirectory) context.workingDirectory = entry.workingDirectory
			Quickshell.execDetached(context)
		} else {
			entry.execute()
		}
		open = false
	}

	TextField {
		id: search
		width: launcher.innerWidth
		placeholder: "Search applications…"
		leadingGlyph: "\uf002"
		clearOnEscape: true

		onAccepted: launcher.launch(launcher.selectedIndex)

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Up) {
				launcher.move(-1);
				event.accepted = true;
			} else if (event.key === Qt.Key_Down) {
				launcher.move(1);
				event.accepted = true;
			}
		}
	}

	ListView {
		id: list
		width: launcher.innerWidth
		height: launcher.innerHeight - search.height - hints.height - launcher.contentSpacing * 2

		model: launcher.results
		currentIndex: launcher.selectedIndex
		clip: true
		spacing: 2
		boundsBehavior: Flickable.StopAtBounds

		delegate: ListRow {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: Theme.rowHeight
			selected: index === launcher.selectedIndex

			IconImage {
				id: icon
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				implicitSize: 24
				source: entry.modelData.icon ? Quickshell.iconPath(entry.modelData.icon, true) : ""
			}

			Text {
				anchors.left: icon.right
				anchors.leftMargin: Theme.space2Half
				anchors.right: parent.right
				anchors.verticalCenter: parent.verticalCenter
				text: entry.modelData.name
				elide: Text.ElideRight
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeLarge
				color: Theme.textBase
			}

			MouseArea {
				anchors.fill: parent
				hoverEnabled: true
				cursorShape: Qt.PointingHandCursor
				onEntered: launcher.selectedIndex = entry.index
				onClicked: launcher.launch(entry.index)
			}
		}

		EmptyState {
			anchors.centerIn: parent
			width: list.width
			glyph: "\uf002"
			message: "No matching applications"
			visible: launcher.results.length === 0
		}
	}

	Row {
		id: hints
		spacing: Theme.space3

		Text {
			text: "↑↓ navigate · ↵ open · esc close"
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textFaint
		}
	}
}
