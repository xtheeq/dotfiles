import QtQuick
import Quickshell
import Quickshell.Widgets
import "../components"

Panel {
	id: launcher
	cardWidth: 620
	cardHeight: 480
	padding: 0
	contentSpacing: 0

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

	// ---- search band --------------------------------------------------------

	Item {
		width: launcher.innerWidth
		height: 52

		Text {
			id: searchGlyph
			anchors.left: parent.left
			anchors.leftMargin: Theme.space4
			anchors.verticalCenter: parent.verticalCenter
			text: "\uf002"
			font.family: Theme.fontIcon
			font.pixelSize: Theme.fontSizeBody
			color: Theme.iconMuted
		}

		Keycap {
			id: escHint
			anchors.right: parent.right
			anchors.rightMargin: Theme.space4
			anchors.verticalCenter: parent.verticalCenter
			label: "esc"
			opacity: search.text.length > 0 ? 1 : 0.5
		}

		TextInput {
			id: search
			anchors.left: searchGlyph.right
			anchors.leftMargin: Theme.space2Half
			anchors.right: escHint.left
			anchors.rightMargin: Theme.space2Half
			anchors.verticalCenter: parent.verticalCenter
			verticalAlignment: TextInput.AlignVCenter
			color: Theme.textBase
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeTitle
			selectionColor: Theme.bgAccent
			selectedTextColor: Theme.onAccent
			selectByMouse: true
			clip: true

			onTextChanged: launcher.selectedIndex = 0

			Keys.onPressed: event => {
				if (event.key === Qt.Key_Up) {
					launcher.move(-1);
					event.accepted = true;
				} else if (event.key === Qt.Key_Down) {
					launcher.move(1);
					event.accepted = true;
				} else if (event.key === Qt.Key_PageUp) {
					launcher.move(-5);
					event.accepted = true;
				} else if (event.key === Qt.Key_PageDown) {
					launcher.move(5);
					event.accepted = true;
				} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
					launcher.launch(launcher.selectedIndex);
					event.accepted = true;
				}
			}
		}

		Text {
			anchors.fill: search
			verticalAlignment: Text.AlignVCenter
			visible: search.text.length === 0
			text: "Search applications…"
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeTitle
			color: Theme.textFaint
		}
	}

	Rectangle {
		width: parent.width
		height: 1
		color: Theme.borderMuted
	}

	// ---- section line -------------------------------------------------------

	Item {
		width: parent.width
		height: 30

		SectionLabel {
			anchors.left: parent.left
			anchors.leftMargin: Theme.space4
			anchors.verticalCenter: parent.verticalCenter
			text: search.text.length > 0 ? "Results" : "Applications"
		}

		Text {
			anchors.right: parent.right
			anchors.rightMargin: Theme.space4
			anchors.verticalCenter: parent.verticalCenter
			text: launcher.results.length
			font.family: Theme.fontMono
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textFaint
		}
	}

	// ---- results ------------------------------------------------------------

	ListView {
		id: list
		x: Theme.space2
		width: launcher.innerWidth - Theme.space4
		height: launcher.innerHeight - 52 - 1 - 30 - 1 - 32

		model: launcher.results
		currentIndex: launcher.selectedIndex
		clip: true
		spacing: 1
		boundsBehavior: Flickable.StopAtBounds

		highlightFollowsCurrentItem: true
		highlightMoveDuration: 120
		highlight: Rectangle {
			radius: Theme.radiusMd
			color: Theme.hover
		}

		delegate: Item {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: 48

			IconImage {
				id: icon
				anchors.left: parent.left
				anchors.leftMargin: Theme.space2
				anchors.verticalCenter: parent.verticalCenter
				implicitSize: 24
				source: entry.modelData.icon ? Quickshell.iconPath(entry.modelData.icon, true) : ""
			}

			Column {
				anchors.left: icon.right
				anchors.leftMargin: Theme.space3
				anchors.right: enterHint.left
				anchors.rightMargin: Theme.space2
				anchors.verticalCenter: parent.verticalCenter
				spacing: 1

				Text {
					width: parent.width
					text: entry.modelData.name
					elide: Text.ElideRight
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeLarge
					font.weight: Theme.fontWeightMedium
					color: Theme.textBase
				}

				Text {
					width: parent.width
					visible: text.length > 0
					text: entry.modelData.comment || ""
					elide: Text.ElideRight
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeCaption
					color: Theme.textMuted
				}
			}

			Keycap {
				id: enterHint
				anchors.right: parent.right
				anchors.rightMargin: Theme.space2
				anchors.verticalCenter: parent.verticalCenter
				label: "↵"
				visible: entry.index === launcher.selectedIndex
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
			message: "Nothing matches “" + search.text + "”"
			visible: launcher.results.length === 0
		}
	}

	Rectangle {
		width: parent.width
		height: 1
		color: Theme.borderMuted
	}

	// ---- footer -------------------------------------------------------------

	Item {
		width: parent.width
		height: 32

		Row {
			anchors.left: parent.left
			anchors.leftMargin: Theme.space4
			anchors.verticalCenter: parent.verticalCenter
			spacing: Theme.space1Half

			Keycap { label: "↑" }
			Keycap { label: "↓" }
			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: "navigate"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textFaint
			}

			Item { width: Theme.space1; height: 1 }

			Keycap { label: "↵" }
			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: "open"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textFaint
			}

			Item { width: Theme.space1; height: 1 }

			Keycap { label: "esc" }
			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: "close"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textFaint
			}
		}
	}
}
