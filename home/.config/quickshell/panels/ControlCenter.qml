import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "../components"

Popup {
	id: drawer
	cardWidth: 420
	cardHeight: 640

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
	property bool lidKeepActive: false
	property bool ppAvailable: false
	property date now: new Date()

	property real cpuPct: 0
	property real memPct: 0
	property real memUsedGb: 0
	property real memTotalGb: 0
	property int tempC: -1
	property var prevCpu: null

	readonly property var battery: UPower.displayDevice

	Timer {
		interval: 1000
		repeat: true
		running: drawer.open
		onTriggered: drawer.now = new Date()
	}

	onOpenChanged: {
		if (open) {
			now = new Date()
			prevCpu = null
			brightGet.running = true
			volGet.running = true
			lidCheck.running = true
			ppCheck.running = true
			if (wifiDevice) wifiDevice.scannerEnabled = true
		} else {
			if (wifiDevice) wifiDevice.scannerEnabled = false
		}
	}

	// ---- lid inhibitor ------------------------------------------------------

	Process {
		id: lidCheck
		command: ["sh", "-c", "pgrep -f '[h]andle-lid-switch' || true"]

		stdout: StdioCollector {
			id: lidCheckOut
			onStreamFinished: drawer.lidKeepActive = lidCheckOut.text.trim().length > 0
		}
	}

	Process {
		id: lidToggle
		command: ["/home/atheeq/.local/bin/lid-inhibit"]

		stdout: StdioCollector {
			id: lidToggleOut
			onStreamFinished: drawer.lidKeepActive = lidToggleOut.text.trim() === "on"
		}
	}

	function toggleLidInhibit() {
		lidToggle.running = true
	}

	Process {
		id: ppCheck
		command: ["busctl", "get-property", "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"]
		onExited: (exitCode, exitStatus) => drawer.ppAvailable = exitCode === 0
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

	// ---- volume (wpctl) -----------------------------------------------------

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

	// ---- brightness (brightnessctl) ----------------------------------------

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

	// ---- clock --------------------------------------------------------------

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
			font.pixelSize: 36
		}

		Text {
			text: drawer.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
			color: drawer.theme.dim
			font.family: "JetBrains Mono"
			font.pixelSize: 12
		}
	}

	// ---- battery ------------------------------------------------------------

	Row {
		width: parent.width
		spacing: 8

		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: drawer.batteryGlyph()
			font.family: "0xProto Nerd Font Mono"
			font.pixelSize: 13
			color: drawer.theme.text
		}

		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: drawer.battery
				? Math.round(drawer.battery.percentage * 100) + "% · " + UPowerDeviceState.toString(drawer.battery.state)
				: "No battery"
			color: drawer.theme.dim
			font.pixelSize: 11
		}
	}

	// ---- system stats (cpu / memory / temperature) ---------------------------

	readonly property string sysStatsScript: [
		"cpu=$(head -1 /proc/stat)",
		"mem=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print t, a}' /proc/meminfo)",
		"temp=",
		"for h in /sys/class/hwmon/hwmon*; do",
		"  case \"$(cat $h/name 2>/dev/null)\" in",
		"    k10temp|coretemp|zenpower) temp=$(cat $h/temp1_input 2>/dev/null); break;;",
		"  esac",
		"done",
		"[ -z \"$temp\" ] && temp=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)",
		"echo \"$cpu\"",
		"echo \"mem $mem\"",
		"echo \"temp $temp\""
	].join("\n")

	Process {
		id: sysStats
		command: ["sh", "-c", drawer.sysStatsScript]

		stdout: StdioCollector {
			id: sysStatsOut
			onStreamFinished: {
				const lines = sysStatsOut.text.trim().split("\n")
				for (let i = 0; i < lines.length; i++) {
					const parts = lines[i].trim().split(/\s+/)
					if (parts[0] === "cpu") {
						// Aggregate /proc/stat line: user nice system idle iowait irq softirq steal
						// (guest fields beyond these repeat time already counted in user/nice).
						const vals = parts.slice(1, 9).map(Number)
						const idle = (vals[3] || 0) + (vals[4] || 0)
						const total = vals.reduce((a, b) => a + (b || 0), 0)
						if (drawer.prevCpu && total > drawer.prevCpu.total) {
							const dTotal = total - drawer.prevCpu.total
							const dIdle = idle - drawer.prevCpu.idle
							drawer.cpuPct = Math.max(0, Math.min(1, (dTotal - dIdle) / dTotal))
						}
						drawer.prevCpu = { total: total, idle: idle }
					} else if (parts[0] === "mem") {
						const memTotal = Number(parts[1])
						const memAvail = Number(parts[2])
						if (memTotal > 0) {
							drawer.memPct = (memTotal - memAvail) / memTotal
							drawer.memTotalGb = memTotal / 1048576
							drawer.memUsedGb = (memTotal - memAvail) / 1048576
						}
					} else if (parts[0] === "temp") {
						const milli = Number(parts[1])
						if (milli > 0) drawer.tempC = Math.round(milli / 1000)
					}
				}
			}
		}
	}

	Timer {
		interval: 1000
		repeat: true
		running: drawer.open
		triggeredOnStart: true
		onTriggered: sysStats.running = true
	}

	Row {
		width: parent.width
		spacing: 10

		StatChip {
			width: (drawer.innerWidth - 20) / 3
			label: "CPU"
			valueText: Math.round(drawer.cpuPct * 100) + "%"
			fraction: drawer.cpuPct
			accent: drawer.theme.accent
			trackColor: drawer.theme.buttonBg
			textColor: drawer.theme.text
			dimColor: drawer.theme.dim
			border.color: drawer.theme.border
		}

		StatChip {
			width: (drawer.innerWidth - 20) / 3
			label: "MEMORY"
			valueText: drawer.memUsedGb >= 1
				? drawer.memUsedGb.toFixed(1) + " GB"
				: Math.round(drawer.memUsedGb * 1024) + " MB"
			fraction: drawer.memPct
			accent: drawer.theme.accent
			trackColor: drawer.theme.buttonBg
			textColor: drawer.theme.text
			dimColor: drawer.theme.dim
			border.color: drawer.theme.border
		}

		StatChip {
			width: (drawer.innerWidth - 20) / 3
			label: "TEMP"
			valueText: drawer.tempC >= 0 ? drawer.tempC + "°C" : "--"
			fraction: drawer.tempC >= 0 ? drawer.tempC / 100 : 0
			accent: drawer.tempC >= 80 ? "#f7768e" : drawer.theme.accent
			trackColor: drawer.theme.buttonBg
			textColor: drawer.theme.text
			dimColor: drawer.theme.dim
			border.color: drawer.theme.border
		}
	}

	// ---- power profile ------------------------------------------------------

	Rectangle {
		width: parent.width
		height: 32
		radius: 10
		color: drawer.theme.inputBg

		Row {
			anchors.fill: parent
			anchors.margins: 3
			spacing: 3

			Repeater {
				model: [
					{ label: "Power saver", value: PowerProfile.PowerSaver },
					{ label: "Balanced", value: PowerProfile.Balanced },
					{ label: "Performance", value: PowerProfile.Performance }
				]

				delegate: Rectangle {
					id: profileButton
					required property var modelData

					width: (parent.width - 6) / 3
					height: parent.height
					radius: 8
					color: drawer.ppAvailable && PowerProfiles.profile === profileButton.modelData.value ? drawer.theme.accent : "transparent"

					Text {
						anchors.centerIn: parent
						text: profileButton.modelData.label
						font.pixelSize: 10
						color: drawer.ppAvailable && PowerProfiles.profile === profileButton.modelData.value
							? "#11111b"
							: drawer.theme.text
						opacity: drawer.ppAvailable ? 1 : 0.4
					}

					MouseArea {
						anchors.fill: parent
						enabled: drawer.ppAvailable
						onClicked: PowerProfiles.profile = profileButton.modelData.value
					}
				}
			}
		}
	}

	// ---- lid switch ---------------------------------------------------------

	Rectangle {
		width: parent.width
		height: 36
		radius: 10
		color: drawer.lidKeepActive ? drawer.theme.buttonBg : drawer.theme.inputBg
		border.color: drawer.lidKeepActive ? drawer.theme.accent : drawer.theme.border
		border.width: 1

		Row {
			anchors.left: parent.left
			anchors.leftMargin: 12
			anchors.verticalCenter: parent.verticalCenter
			spacing: 8

			Text {
				text: "\uf109"
				font.family: "0xProto Nerd Font Mono"
				font.pixelSize: 13
				color: drawer.theme.text
			}

			Text {
				text: "Keep running with lid closed"
				color: drawer.theme.text
				font.pixelSize: 11
			}
		}

		Text {
			anchors.right: parent.right
			anchors.rightMargin: 12
			anchors.verticalCenter: parent.verticalCenter
			text: drawer.lidKeepActive ? "On" : "Off"
			color: drawer.lidKeepActive ? drawer.theme.accent : drawer.theme.dim
			font.pixelSize: 11
		}

		MouseArea {
			anchors.fill: parent
			onClicked: drawer.toggleLidInhibit()
		}
	}

	// ---- quick tiles --------------------------------------------------------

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
					width: 130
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

	// ---- volume -------------------------------------------------------------

	Column {
		width: parent.width
		spacing: 6

		Row {
			width: parent.width
			spacing: 8

			Text {
				text: drawer.muted ? "\uf026" : "\uf028"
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
				text: Math.round(drawer.volume * 100) + "%"
				color: drawer.theme.dim
				font.pixelSize: 11
			}

			Text {
				text: drawer.muted ? " (muted)" : ""
				color: drawer.theme.dim
				font.pixelSize: 11
			}
		}

		Slider {
			width: parent.width
			value: drawer.volume
			accent: drawer.theme.accent
			trackColor: drawer.theme.buttonBg
			onMoved: v => drawer.volume = v
			onCommitted: v => drawer.setVolume(v)
		}

		Row {
			width: parent.width
			spacing: 8

			Text {
				text: drawer.muted ? "\uf131  Unmute" : "\uf130  Mute"
				color: drawer.theme.dim
				font.pixelSize: 10
				font.family: "0xProto Nerd Font Mono"
			}

			MouseArea {
				anchors.left: parent.left
				width: parent.width
				height: parent.height
				onClicked: drawer.toggleMute()
			}
		}
	}

	// ---- brightness ---------------------------------------------------------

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

	// ---- shortcuts ----------------------------------------------------------

	Row {
		width: parent.width
		spacing: 8

		Repeater {
			model: [
				{ glyph: "\uf009", signal: "launcher" },
				{ glyph: "\uf0ea", signal: "clipboard" },
				{ glyph: "\uf0f3", signal: "notifications" },
				{ glyph: "\uf023", signal: "lock" },
				{ glyph: "\uf011", signal: "session" }
			]

			delegate: Rectangle {
				id: shortcut
				required property var modelData

				width: (drawer.innerWidth - 4 * 8) / 5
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
