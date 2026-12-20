import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import "../components"

// Left-side control center drawer. When open it reserves exclusive space,
// so tiled windows shrink instead of hiding underneath it.
PanelWindow {
	id: drawer

	property bool open: false
	property bool dnd: false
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

	signal dndToggled()
	signal networkRequested()
	signal launcherRequested()
	signal clipboardRequested()
	signal notificationsRequested()
	signal sessionRequested()
	signal lockRequested()

	anchors {
		left: true
		top: true
		bottom: true
	}

	implicitWidth: 320
	exclusiveZone: open ? implicitWidth : 0
	exclusionMode: ExclusionMode.Normal

	visible: open
	color: theme.bg
	focusable: open

	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "quickshell-control-center"
	WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

	contentItem {
		focus: drawer.open

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Escape) {
				drawer.open = false;
				event.accepted = true;
			}
		}
	}

	// ---- state --------------------------------------------------------------

	readonly property var wifiDevice: {
		const devices = Networking.devices.values
		for (let i = 0; i < devices.length; i++)
			if (devices[i].type === DeviceType.Wifi)
				return devices[i]
		return null
	}

	readonly property var connectedSsid: {
		if (!drawer.wifiDevice) return ""
		const list = drawer.wifiDevice.networks.values
		for (let i = 0; i < list.length; i++)
			if (list[i].connected)
				return list[i].name
		return ""
	}

	readonly property var btAdapter: Bluetooth.defaultAdapter

	readonly property var btConnectedCount: {
		if (!drawer.btAdapter) return 0
		const list = drawer.btAdapter.devices.values
		let n = 0
		for (let i = 0; i < list.length; i++)
			if (list[i].connected)
				n++
		return n
	}

	property real volume: 0
	property bool muted: false

	property int brightnessPct: 50
	property date now: new Date()

	Timer {
		interval: 1000
		repeat: true
		running: drawer.open
		onTriggered: drawer.now = new Date()
	}

	onOpenChanged: {
		if (open) {
			now = new Date()
			brightGet.running = true
			volGet.running = true
		}
	}

	Process {
		id: volGet
		command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

		stdout: StdioCollector {
			id: volOut
			onStreamFinished: {
				const text = volOut.text
				const match = text.match(/Volume:\s*([0-9.]+)/)
				if (match) drawer.volume = parseFloat(match[1])
				drawer.muted = text.includes("[MUTED]")
			}
		}
	}

	Process { id: volSet }

	function setVolume(v) {
		volSet.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(v * 100) + "%"]
		volSet.running = true
	}

	Process { id: muteSet }

	Timer {
		id: volRefresh
		interval: 300
		onTriggered: volGet.running = true
	}

	function toggleMute() {
		muteSet.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
		muteSet.running = true
		volRefresh.restart()
	}

	Process {
		id: brightGet
		command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d '%'"]

		stdout: StdioCollector {
			id: brightOut
			onStreamFinished: {
				const v = parseInt(brightOut.text)
				if (!isNaN(v)) drawer.brightnessPct = v
			}
		}
	}

	Process { id: brightSet }

	function setBrightness(delta) {
		brightnessPct = Math.max(1, Math.min(100, brightnessPct + delta))
		brightSet.command = ["brightnessctl", "-q", "set", brightnessPct + "%"]
		brightSet.running = true
	}

	// ---- layout -------------------------------------------------------------

	Column {
		anchors.fill: parent
		anchors.margins: 16
		spacing: 14

		// clock
		Column {
			width: parent.width
			spacing: 2

			Text {
				text: {
					const h = drawer.now.getHours().toString().padStart(2, "0")
					const m = drawer.now.getMinutes().toString().padStart(2, "0")
					return h + ":" + m
				}
				color: drawer.theme.text
				font.family: "JetBrains Mono"
				font.weight: Font.Light
				font.pixelSize: 44
			}

			Text {
				text: drawer.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
				color: drawer.theme.dim
				font.family: "JetBrains Mono"
				font.pixelSize: 12
			}
		}

		// quick tiles
		Grid {
			width: parent.width
			columns: 2
			spacing: 10

			// Wi-Fi
			Rectangle {
				width: (parent.width - 10) / 2
				height: 64
				radius: 12
				color: Networking.wifiEnabled ? drawer.theme.buttonBg : drawer.theme.inputBg
				border.color: Networking.wifiEnabled ? drawer.theme.accent : drawer.theme.border
				border.width: 1

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 3

					Text {
						text: "Wi-Fi"
						color: drawer.theme.text
						font.pixelSize: 12
						font.bold: true
					}

					Text {
						text: Networking.wifiEnabled ? (drawer.connectedSsid || "On") : "Off"
						color: drawer.theme.dim
						font.pixelSize: 10
						width: 110
						elide: Text.ElideRight
					}
				}

				MouseArea {
					anchors.fill: parent
					onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
				}
			}

			// Bluetooth
			Rectangle {
				width: (parent.width - 10) / 2
				height: 64
				radius: 12
				color: drawer.btAdapter && drawer.btAdapter.enabled ? drawer.theme.buttonBg : drawer.theme.inputBg
				border.color: drawer.btAdapter && drawer.btAdapter.enabled ? drawer.theme.accent : drawer.theme.border
				border.width: 1

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 3

					Text {
						text: "Bluetooth"
						color: drawer.theme.text
						font.pixelSize: 12
						font.bold: true
					}

					Text {
						text: drawer.btAdapter && drawer.btAdapter.enabled
							? (drawer.btConnectedCount > 0 ? drawer.btConnectedCount + " connected" : "On")
							: "Off"
						color: drawer.theme.dim
						font.pixelSize: 10
					}
				}

				MouseArea {
					anchors.fill: parent
					onClicked: {
						if (drawer.btAdapter) drawer.btAdapter.enabled = !drawer.btAdapter.enabled;
					}
				}
			}

			// Do not disturb
			Rectangle {
				width: (parent.width - 10) / 2
				height: 64
				radius: 12
				color: drawer.dnd ? drawer.theme.buttonBg : drawer.theme.inputBg
				border.color: drawer.dnd ? drawer.theme.accent : drawer.theme.border
				border.width: 1

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 3

					Text {
						text: "Do not disturb"
						color: drawer.theme.text
						font.pixelSize: 12
						font.bold: true
					}

					Text {
						text: drawer.dnd ? "On" : "Off"
						color: drawer.theme.dim
						font.pixelSize: 10
					}
				}

				MouseArea {
					anchors.fill: parent
					onClicked: drawer.dndToggled()
				}
			}

			// Network details
			Rectangle {
				width: (parent.width - 10) / 2
				height: 64
				radius: 12
				color: drawer.theme.inputBg
				border.color: drawer.theme.border
				border.width: 1

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 3

					Text {
						text: "Network"
						color: drawer.theme.text
						font.pixelSize: 12
						font.bold: true
					}

					Text {
						text: "Wi-Fi & Bluetooth →"
						color: drawer.theme.dim
						font.pixelSize: 10
					}
				}

				MouseArea {
					anchors.fill: parent
					onClicked: drawer.networkRequested()
				}
			}
		}

		// volume
		Column {
			width: parent.width
			spacing: 6

			Row {
				width: parent.width
				spacing: 8

				Text {
					text: drawer.audio && drawer.audio.muted ? "\uf026" : "\uf028"
					font.family: "0xProto Nerd Font Mono"
					font.pixelSize: 13
					color: drawer.theme.text
				}

				Text {
					text: "Volume"
					color: drawer.theme.text
					font.pixelSize: 11
				}

				Item { width: 1; height: 1 }

				Text {
					text: drawer.audio ? Math.round(drawer.audio.volume * 100) + "%" : ""
					color: drawer.theme.dim
					font.pixelSize: 11
				}

				Text {
					text: drawer.audio && drawer.audio.muted ? " (muted)" : ""
					color: drawer.theme.dim
					font.pixelSize: 11
				}
			}

			Slider {
				width: parent.width
				value: drawer.audio ? drawer.audio.volume : 0
				accent: drawer.theme.accent
				trackColor: drawer.theme.buttonBg
				onMoved: v => {
					if (drawer.audio) drawer.audio.volume = v;
				}
			}

			Row {
				width: parent.width
				spacing: 8

				Text {
					text: drawer.audio && drawer.audio.muted ? "\uf131  Unmute" : "\uf130  Mute"
					color: drawer.theme.dim
					font.pixelSize: 10
					font.family: "0xProto Nerd Font Mono"
				}

				MouseArea {
					anchors.left: parent.left
					width: parent.width
					height: parent.height
					onClicked: {
						if (drawer.audio) drawer.audio.muted = !drawer.audio.muted;
					}
				}
			}
		}

		// brightness
		Column {
			width: parent.width
			spacing: 6

			Row {
				width: parent.width
				spacing: 8

				Text {
					text: "\uf185"
					font.family: "0xProto Nerd Font Mono"
					font.pixelSize: 13
					color: drawer.theme.text
				}

				Text {
					text: "Brightness"
					color: drawer.theme.text
					font.pixelSize: 11
				}

				Item { width: 1; height: 1 }

				Text {
					text: drawer.brightnessPct + "%"
					color: drawer.theme.dim
					font.pixelSize: 11
				}

				Text {
					text: "\uf068"
					font.family: "0xProto Nerd Font Mono"
					font.pixelSize: 11
					color: drawer.theme.dim
				}

				MouseArea {
					width: 16
					height: 16
					onClicked: drawer.setBrightness(-5)
				}

				Text {
					text: "\uf067"
					font.family: "0xProto Nerd Font Mono"
					font.pixelSize: 11
					color: drawer.theme.dim
				}

				MouseArea {
					width: 16
					height: 16
					onClicked: drawer.setBrightness(5)
				}
			}

			Rectangle {
				width: parent.width
				height: 4
				radius: 2
				color: drawer.theme.buttonBg

				Rectangle {
					width: parent.width * drawer.brightnessPct / 100
					height: parent.height
					radius: 2
					color: drawer.theme.accent
				}
			}
		}

		Item { width: 1; height: 1 }

		// shortcuts
		Row {
			width: parent.width
			spacing: 8

			Repeater {
				model: [
					{ glyph: "\uf009", tip: "Launcher", signal: "launcher" },
					{ glyph: "\uf0ea", tip: "Clipboard", signal: "clipboard" },
					{ glyph: "\uf0f3", tip: "Notifications", signal: "notifications" },
					{ glyph: "\uf023", tip: "Lock", signal: "lock" },
					{ glyph: "\uf011", tip: "Session", signal: "session" }
				]

				delegate: Rectangle {
					id: shortcut
					required property var modelData

					width: (drawer.width - 32 - 4 * 8) / 5
					height: 40
					radius: 10
					color: shortcutHover.containsMouse ? drawer.theme.buttonBg : drawer.theme.inputBg

					Text {
						anchors.centerIn: parent
						text: shortcut.modelData.glyph
						font.family: "0xProto Nerd Font Mono"
						font.pixelSize: 14
						color: drawer.theme.text
					}

					MouseArea {
						id: shortcutHover
						anchors.fill: parent
						hoverEnabled: true
						onClicked: {
							if (shortcut.modelData.signal === "launcher") drawer.launcherRequested()
							else if (shortcut.modelData.signal === "clipboard") drawer.clipboardRequested()
							else if (shortcut.modelData.signal === "notifications") drawer.notificationsRequested()
							else if (shortcut.modelData.signal === "lock") drawer.lockRequested()
							else if (shortcut.modelData.signal === "session") drawer.sessionRequested()
						}
					}
				}
			}
		}
	}
}
