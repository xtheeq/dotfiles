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
	cardWidth: 420
	cardHeight: 580
	padding: Theme.space4
	contentSpacing: 0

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

	readonly property var btConnectedCount: {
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

	function toggleLidInhibit() {
		lidToggle.running = true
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

	// ---- content ------------------------------------------------------------

	Flickable {
		width: controlCenter.innerWidth
		height: controlCenter.innerHeight
		contentHeight: layout.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		ColumnLayout {
			id: layout
			width: parent.width
			spacing: Theme.space2Half

			// Clock and battery.
			RowLayout {
				Layout.fillWidth: true
				spacing: Theme.space2

				ColumnLayout {
					spacing: 2

					Text {
						text: {
							const h = controlCenter.now.getHours().toString().padStart(2, "0")
							const m = controlCenter.now.getMinutes().toString().padStart(2, "0")
							return h + ":" + m
						}
						color: Theme.textBase
						font.family: Theme.fontMono
						font.weight: Font.Light
						font.pixelSize: Theme.fontSizeClock
					}

					Text {
						text: controlCenter.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
						color: Theme.textMuted
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
					}
				}

				Item { Layout.fillWidth: true }

				RowLayout {
					spacing: Theme.space1Half

					Text {
						text: controlCenter.batteryGlyph()
						font.family: Theme.fontIcon
						font.pixelSize: Theme.fontSizeLabel
						color: Theme.iconBase
					}

					Text {
						text: controlCenter.battery
							? Math.round(controlCenter.battery.percentage * 100) + "%"
							: "No battery"
						color: Theme.textMuted
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
					}
				}
			}

			// Power profile.
			SegmentedControl {
				Layout.fillWidth: true
				Layout.preferredHeight: Theme.controlHeight

				model: ["Power saver", "Balanced", "Performance"]
				currentIndex: !controlCenter.ppAvailable ? 1
					: PowerProfiles.profile === PowerProfile.PowerSaver ? 0
					: PowerProfiles.profile === PowerProfile.Performance ? 2
					: 1
				opacity: controlCenter.ppAvailable ? 1 : 0.5

				onSelected: index => {
					if (!controlCenter.ppAvailable) return
					PowerProfiles.profile = index === 0 ? PowerProfile.PowerSaver
						: index === 2 ? PowerProfile.Performance
						: PowerProfile.Balanced
				}
			}

			// Lid switch.
			Rectangle {
				Layout.fillWidth: true
				Layout.preferredHeight: 36
				radius: Theme.radiusMd
				color: Theme.layer1
				border.width: 1
				border.color: controlCenter.lidKeepActive ? Theme.borderStrong : Theme.borderMuted

				Row {
					anchors.left: parent.left
					anchors.leftMargin: Theme.space3
					anchors.verticalCenter: parent.verticalCenter
					spacing: Theme.space2

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: "\uf109"
						font.family: Theme.fontIcon
						font.pixelSize: Theme.fontSizeLabel
						color: Theme.iconBase
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: "Keep running with lid closed"
						color: Theme.textBase
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
					}
				}

				Text {
					anchors.right: parent.right
					anchors.rightMargin: Theme.space3
					anchors.verticalCenter: parent.verticalCenter
					text: controlCenter.lidKeepActive ? "On" : "Off"
					color: controlCenter.lidKeepActive ? Theme.textAccent : Theme.textFaint
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeCaption
				}

				MouseArea {
					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: controlCenter.toggleLidInhibit()
				}
			}

			// Quick tiles.
			GridLayout {
				Layout.fillWidth: true
				columns: 2
				columnSpacing: Theme.space2Half
				rowSpacing: Theme.space2Half

				QuickTile {
					Layout.fillWidth: true
					Layout.preferredHeight: 64
					title: "Wi-Fi"
					glyph: "\uf1eb"
					active: Networking.wifiEnabled
					subtitle: Networking.wifiEnabled ? (controlCenter.connectedSsid || "On") : "Off"
					onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
				}

				QuickTile {
					Layout.fillWidth: true
					Layout.preferredHeight: 64
					title: "Bluetooth"
					glyph: "\uf293"
					active: controlCenter.btAdapter && controlCenter.btAdapter.enabled
					subtitle: controlCenter.btAdapter && controlCenter.btAdapter.enabled
						? (controlCenter.btConnectedCount > 0 ? controlCenter.btConnectedCount + " connected" : "On")
						: "Off"
					onClicked: if (controlCenter.btAdapter) controlCenter.btAdapter.enabled = !controlCenter.btAdapter.enabled
				}

				QuickTile {
					Layout.fillWidth: true
					Layout.preferredHeight: 64
					title: "Do not disturb"
					glyph: "\uf0f3"
					active: controlCenter.dnd
					subtitle: controlCenter.dnd ? "On" : "Off"
					onClicked: controlCenter.dndToggled()
				}

				QuickTile {
					Layout.fillWidth: true
					Layout.preferredHeight: 64
					title: "Network"
					glyph: "\uf0ac"
					subtitle: "Wi-Fi & Bluetooth →"
					onClicked: controlCenter.networkRequested()
				}
			}

			// Volume.
			RowLayout {
				Layout.fillWidth: true
				spacing: Theme.space2

				Text {
					text: controlCenter.muted ? "\uf026" : "\uf028"
					font.family: Theme.fontIcon
					font.pixelSize: Theme.fontSizeLabel
					color: Theme.iconBase
				}

				SectionLabel { text: "Volume" }

				Item { Layout.fillWidth: true }

				Text {
					text: Math.round(controlCenter.volume * 100) + "%"
					color: Theme.textMuted
					font.family: Theme.fontMono
					font.pixelSize: Theme.fontSizeCaption
				}

				IconButton {
					size: 24
					glyph: "\uf131"
					label: controlCenter.muted ? "Unmute" : "Mute"
					onClicked: if (controlCenter.sinkAudio) controlCenter.sinkAudio.muted = !controlCenter.sinkAudio.muted
				}
			}

			Slider {
				Layout.fillWidth: true
				value: controlCenter.volume
				onMoved: v => { if (controlCenter.sinkAudio) controlCenter.sinkAudio.volume = v }
			}

			// Brightness.
			RowLayout {
				Layout.fillWidth: true
				spacing: Theme.space2

				Text {
					text: "\uf185"
					font.family: Theme.fontIcon
					font.pixelSize: Theme.fontSizeLabel
					color: Theme.iconBase
				}

				SectionLabel { text: "Brightness" }

				Item { Layout.fillWidth: true }

				Text {
					text: controlCenter.brightnessPct + "%"
					color: Theme.textMuted
					font.family: Theme.fontMono
					font.pixelSize: Theme.fontSizeCaption
				}

				IconButton {
					size: 24
					glyph: "\uf068"
					label: "Dim"
					onClicked: controlCenter.applyBrightness(controlCenter.brightnessPct - 5)
				}

				IconButton {
					size: 24
					glyph: "\uf067"
					label: "Brighten"
					onClicked: controlCenter.applyBrightness(controlCenter.brightnessPct + 5)
				}
			}

			Slider {
				Layout.fillWidth: true
				value: controlCenter.brightnessPct / 100
				onMoved: v => controlCenter.brightnessPct = Math.round(v * 100)
				onCommitted: v => controlCenter.applyBrightness(v * 100)
			}

			Item { Layout.preferredHeight: Theme.space1 }

			// Shortcuts.
			Item {
				Layout.fillWidth: true
				Layout.preferredHeight: 36

				Row {
					anchors.centerIn: parent
					spacing: Theme.space2

					IconButton { size: 36; glyph: "\uf009"; label: "App launcher"; onClicked: controlCenter.launcherRequested() }
					IconButton { size: 36; glyph: "\uf0ea"; label: "Clipboard"; onClicked: controlCenter.clipboardRequested() }
					IconButton { size: 36; glyph: "\uf0f3"; label: "Notifications"; onClicked: controlCenter.notificationsRequested() }
					IconButton { size: 36; glyph: "\uf023"; label: "Lock"; onClicked: controlCenter.lockRequested() }
					IconButton { size: 36; glyph: "\uf011"; label: "Session menu"; onClicked: controlCenter.sessionRequested() }
				}
			}
		}
	}
}
