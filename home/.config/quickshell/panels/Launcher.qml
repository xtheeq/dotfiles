import QtQuick
import Quickshell
import Quickshell.Widgets
import "../components"

Popup {
	id: launcher
	cardWidth: 560
	cardHeight: 420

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
			search.forceActiveFocus();
		}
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

	Rectangle {
		width: launcher.innerWidth
		height: 46
		radius: 10
		color: launcher.theme.inputBg

		Text {
			anchors.centerIn: parent
			text: "Search…"
			color: launcher.theme.dim
			font.pixelSize: 16
			visible: search.text.length === 0
		}

		TextInput {
			id: search
			anchors.fill: parent
			anchors.leftMargin: 14
			anchors.rightMargin: 14

			verticalAlignment: TextInput.AlignVCenter
			color: launcher.theme.text
			font.pixelSize: 16
			selectionColor: launcher.theme.accent
			selectByMouse: true

			onTextChanged: launcher.selectedIndex = 0

			Keys.onPressed: event => {
				if (event.key === Qt.Key_Up) {
					launcher.selectedIndex = Math.max(0, launcher.selectedIndex - 1);
					event.accepted = true;
				} else if (event.key === Qt.Key_Down) {
					launcher.selectedIndex = Math.min(launcher.results.length - 1, launcher.selectedIndex + 1);
					event.accepted = true;
				} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
					launcher.launch(launcher.selectedIndex);
					event.accepted = true;
				}
			}
		}
	}

	ListView {
		id: list
		width: launcher.innerWidth
		height: launcher.innerHeight - 56

		model: launcher.results
		currentIndex: launcher.selectedIndex

		clip: true
		spacing: 2
		boundsBehavior: Flickable.StopAtBounds

		delegate: Rectangle {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: 44
			radius: 8
			color: index === launcher.selectedIndex ? launcher.theme.buttonBg : "transparent"

			IconImage {
				id: icon
				anchors.left: parent.left
				anchors.leftMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				implicitSize: 26
				source: entry.modelData.icon ? Quickshell.iconPath(entry.modelData.icon, true) : ""
			}

			Text {
				anchors.left: icon.right
				anchors.leftMargin: 10
				anchors.verticalCenter: parent.verticalCenter
				text: entry.modelData.name
				color: launcher.theme.text
				font.pixelSize: 15
			}

			MouseArea {
				anchors.fill: parent
				hoverEnabled: true
				onEntered: launcher.selectedIndex = entry.index
				onClicked: launcher.launch(entry.index)
			}
		}

		Text {
			anchors.centerIn: parent
			visible: launcher.results.length === 0
			text: "No matching applications"
			color: launcher.theme.dim
			font.pixelSize: 14
		}
	}
}
