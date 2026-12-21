import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import "../components"

Panel {
	id: controlCenter
	cardWidth: 380
	cardHeight: 520
	padding: Theme.space4
	contentSpacing: Theme.space2

	property bool dnd: false

	signal dndToggled()
	signal networkRequested()
	signal launcherRequested()
	signal clipboardRequested()
	signal notificationsRequested()
	signal sessionRequested()
	signal lockRequested()

	// ---- state --------------------------------------------------------------

	readonly property var wifiDevice: {
		const devices = Networking.devices.values
		for (let i = 0; i < devices.length; i++)
			if (devices[i].type === DeviceType.Wifi)
				return devices[i]
		return null
	}

	readonly property string connectedSsid: {
		if (!controlCenter.wifiDevice) return ""
		const list = controlCenter.wifiDevice.networks.values
		for (let i = 0; i < list.length; i++)
			if (list[i].connected)
				return list[i].name
		return ""
	}

	readonly property var btAdapter: Bluetooth.defaultAdapter

	readonly property int btConnectedCount: {
		if (!controlCenter.btAdapter) return 0
		const list = controlCenter.btAdapter.devices.values
		let n = 0
		for (let i = 0; i < list.length; i++)
			if (list[i].connected)
				n++
		return n
	}

	// Audio comes from Pipewire directly, so the sliders are live.
	PwObjectTracker {
		objects: [ Pipewire.defaultAudioSink ]
	}

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var sinkAudio: sink ? sink.audio : null
	readonly property real volume: sinkAudio ? sinkAudio.volume : 0
	readonly property bool muted: sinkAudio ? sinkAudio.muted : false

	property int brightnessPct: 50
	property bool lidKeepActive: false
	property bool ppAvailable: false
	property date now: new Date()

	readonly property var battery: UPower.displayDevice
	readonly property real batteryLevel: battery ? battery.percentage : -1

	Timer {
		interval: 1000
		repeat: true
		running: controlCenter.open
		onTriggered: controlCenter.now = new Date()
	}

	onOpenChanged: {
		if (open) {
			now = new Date()
			brightGet.running = true
			lidCheck.running = true
			ppCheck.running = true
			if (wifiDevice) wifiDevice.scannerEnabled = true
		} else {
			if (wifiDevice) wifiDevice.scannerEnabled = false
		}
	}

	function batteryGlyph() {
		if (!battery) return "\uf244"
		if (battery.state === UPowerDeviceState.Charging) return "\uf0e7"
		const p = battery.percentage * 100
		if (p >= 87) return "\uf240"
		if (p >= 62) return "\uf241"
		if (p >= 37) return "\uf242"
		if (p >= 12) return "\uf243"
		return "\uf244"
	}

	// ---- lid inhibitor ------------------------------------------------------

	Process {
		id: lidCheck
		command: ["sh", "-c", "pgrep -f '[h]andle-lid-switch' || true"]

		stdout: StdioCollector {
			id: lidCheckOut
			onStreamFinished: controlCenter.lidKeepActive = lidCheckOut.text.trim().length > 0
		}
	}

	Process {
		id: lidToggle
		command: ["/home/atheeq/.local/bin/lid-inhibit"]

		stdout: StdioCollector {
			id: lidToggleOut
			onStreamFinished: controlCenter.lidKeepActive = lidToggleOut.text.trim() === "on"
		}
	}

	Process {
		id: ppCheck
		command: ["busctl", "get-property", "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"]
		onExited: (exitCode, exitStatus) => controlCenter.ppAvailable = exitCode === 0
	}

	// ---- brightness ---------------------------------------------------------

	Process {
		id: brightGet
		command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d '%'"]

		stdout: StdioCollector {
			id: brightOut
			onStreamFinished: {
				const v = parseInt(brightOut.text)
				if (!isNaN(v)) controlCenter.brightnessPct = v
			}
		}
	}

	Process { id: brightSet }

	function applyBrightness(pct) {
		controlCenter.brightnessPct = Math.max(1, Math.min(100, Math.round(pct)))
		brightSet.command = ["brightnessctl", "-q", "set", controlCenter.brightnessPct + "%"]
		brightSet.running = true
	}

	// ---- header -------------------------------------------------------------

	Item {
		width: parent.width
		height: 46

		Column {
			anchors.left: parent.left
			anchors.verticalCenter: parent.verticalCenter
			spacing: 1

			Text {
				text: {
					const h = controlCenter.now.getHours().toString().padStart(2, "0")
					const m = controlCenter.now.getMinutes().toString().padStart(2, "0")
					return h + ":" + m
				}
				color: Theme.textBase
				font.family: Theme.fontMono
				font.weight: Font.Medium
				font.pixelSize: Theme.fontSizeClock
			}

			Text {
				text: controlCenter.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
				color: Theme.textMuted
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
			}
		}

		Column {
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			spacing: 4

			Row {
				anchors.right: parent.right
				spacing: Theme.space1

				Text {
					text: controlCenter.batteryGlyph()
					font.family: Theme.fontIcon
					font.pixelSize: Theme.fontSizeCaption
					color: Theme.iconMuted
				}

				Text {
					text: controlCenter.batteryLevel >= 0 ? Math.round(controlCenter.batteryLevel * 100) + "%" : "AC"
					font.family: Theme.fontMono
					font.pixelSize: Theme.fontSizeCaption
					color: Theme.textMuted
				}
			}

			Rectangle {
				anchors.right: parent.right
				width: 44
				height: 3
				radius: 1.5
				color: Theme.layer3

				Rectangle {
					width: parent.width * Math.max(0, Math.min(1, controlCenter.batteryLevel))
					height: parent.height
					radius: 1.5
					color: controlCenter.batteryLevel < 0.15 ? Theme.danger : Theme.textBase
				}
			}
		}
	}

	Rectangle { width: parent.width; height: 1; color: Theme.borderMuted }

	// ---- connectivity -------------------------------------------------------

	Column {
		width: parent.width
		spacing: 0

		ToggleRow {
			width: parent.width
			label: "Wi-Fi"
			detail: Networking.wifiEnabled ? (controlCenter.connectedSsid || "On") : "Off"
			checked: Networking.wifiEnabled
			onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
		}

		ToggleRow {
			width: parent.width
			label: "Bluetooth"
			detail: controlCenter.btAdapter && controlCenter.btAdapter.enabled
				? (controlCenter.btConnectedCount > 0 ? controlCenter.btConnectedCount + " connected" : "On")
				: "Off"
			checked: controlCenter.btAdapter && controlCenter.btAdapter.enabled
			onToggled: if (controlCenter.btAdapter) controlCenter.btAdapter.enabled = !controlCenter.btAdapter.enabled
		}

		ToggleRow {
			width: parent.width
			label: "Do not disturb"
			detail: controlCenter.dnd ? "On" : "Off"
			checked: controlCenter.dnd
			onToggled: controlCenter.dndToggled()
		}
	}

	Rectangle { width: parent.width; height: 1; color: Theme.borderMuted }

	// ---- volume -------------------------------------------------------------

	Column {
		width: parent.width
		spacing: Theme.space1

		Item {
			width: parent.width
			height: 20

			Text {
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				text: "Volume"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeBody
				color: Theme.textMuted
			}

			Text {
				anchors.right: muteButton.left
				anchors.rightMargin: Theme.space2
				anchors.verticalCenter: parent.verticalCenter
				text: Math.round(controlCenter.volume * 100) + "%"
				font.family: Theme.fontMono
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textBase
			}

			IconButton {
				id: muteButton
				anchors.right: parent.right
				anchors.verticalCenter: parent.verticalCenter
				size: 20
				glyph: controlCenter.muted ? "\uf026" : "\uf028"
				label: controlCenter.muted ? "Unmute" : "Mute"
				onClicked: if (controlCenter.sinkAudio) controlCenter.sinkAudio.muted = !controlCenter.sinkAudio.muted
			}
		}

		Slider {
			width: parent.width
			value: controlCenter.volume
			onMoved: v => { if (controlCenter.sinkAudio) controlCenter.sinkAudio.volume = v }
		}
	}

	// ---- brightness ---------------------------------------------------------

	Column {
		width: parent.width
		spacing: Theme.space1

		Item {
			width: parent.width
			height: 20

			Text {
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				text: "Brightness"
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeBody
				color: Theme.textMuted
			}

			Text {
				anchors.right: dimButton.left
				anchors.rightMargin: Theme.space2
				anchors.verticalCenter: parent.verticalCenter
				text: controlCenter.brightnessPct + "%"
				font.family: Theme.fontMono
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textBase
			}

			IconButton {
				id: dimButton
				anchors.right: brightButton.left
				anchors.rightMargin: Theme.space1
				anchors.verticalCenter: parent.verticalCenter
				size: 20
				glyph: "\uf068"
				label: "Dim"
				onClicked: controlCenter.applyBrightness(controlCenter.brightnessPct - 5)
			}

			IconButton {
				id: brightButton
				anchors.right: parent.right
				anchors.verticalCenter: parent.verticalCenter
				size: 20
				glyph: "\uf067"
				label: "Brighten"
				onClicked: controlCenter.applyBrightness(controlCenter.brightnessPct + 5)
			}
		}

		Slider {
			width: parent.width
			value: controlCenter.brightnessPct / 100
			onMoved: v => controlCenter.brightnessPct = Math.round(v * 100)
			onCommitted: v => controlCenter.applyBrightness(v * 100)
		}
	}

	Rectangle { width: parent.width; height: 1; color: Theme.borderMuted }

	// ---- power --------------------------------------------------------------

	Column {
		width: parent.width
		spacing: Theme.space1

		Row {
			width: parent.width

			SectionLabel {
				anchors.verticalCenter: parent.verticalCenter
				text: "Power profile"
			}
		}

		SegmentedControl {
			width: parent.width
			opacity: controlCenter.ppAvailable ? 1 : 0.5

			model: ["Power saver", "Balanced", "Performance"]
			currentIndex: !controlCenter.ppAvailable ? 1
				: PowerProfiles.profile === PowerProfile.PowerSaver ? 0
				: PowerProfiles.profile === PowerProfile.Performance ? 2
				: 1

			onSelected: index => {
				if (!controlCenter.ppAvailable) return
				PowerProfiles.profile = index === 0 ? PowerProfile.PowerSaver
					: index === 2 ? PowerProfile.Performance
					: PowerProfile.Balanced
			}
		}

		ToggleRow {
			width: parent.width
			label: "Keep awake with lid closed"
			detail: controlCenter.lidKeepActive ? "On" : "Off"
			checked: controlCenter.lidKeepActive
			onToggled: lidToggle.running = true
		}
	}

	Rectangle { width: parent.width; height: 1; color: Theme.borderMuted }

	// ---- shortcuts ----------------------------------------------------------

	Item {
		width: parent.width
		height: 32

		Row {
			anchors.centerIn: parent
			spacing: Theme.space2

			IconButton { size: 28; glyph: "\uf009"; label: "App launcher"; onClicked: controlCenter.launcherRequested() }
			IconButton { size: 28; glyph: "\uf0ea"; label: "Clipboard"; onClicked: controlCenter.clipboardRequested() }
			IconButton { size: 28; glyph: "\uf0f3"; label: "Notifications"; onClicked: controlCenter.notificationsRequested() }
			IconButton { size: 28; glyph: "\uf023"; label: "Lock"; onClicked: controlCenter.lockRequested() }
			IconButton { size: 28; glyph: "\uf011"; label: "Session menu"; onClicked: controlCenter.sessionRequested() }
			IconButton { size: 28; glyph: "\uf1eb"; label: "Network"; onClicked: controlCenter.networkRequested() }
		}
	}
}
