import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import "../components"

Popup {
	id: network
	cardWidth: 460
	cardHeight: 540

	// 0 = wifi, 1 = bluetooth
	property int tab: 0

	// ---- wifi state ---------------------------------------------------------

	readonly property var wifiDevice: {
		const devices = Networking.devices.values
		for (let i = 0; i < devices.length; i++)
			if (devices[i].type === DeviceType.Wifi)
				return devices[i]
		return null
	}

	readonly property var wiredDevice: {
		const devices = Networking.devices.values
		for (let i = 0; i < devices.length; i++)
			if (devices[i].type === DeviceType.Wired)
				return devices[i]
		return null
	}

	readonly property var networks: {
		if (!network.wifiDevice) return []
		const list = network.wifiDevice.networks.values.slice()
		list.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
		return list
	}

	readonly property var connectedNetwork: {
		for (const n of network.networks)
			if (n.connected) return n
		return null
	}

	property var pendingNetwork: null
	property string error: ""

	// ---- bluetooth state ----------------------------------------------------

	readonly property var btAdapter: Bluetooth.defaultAdapter

	readonly property var btDevices: {
		if (!network.btAdapter) return []
		const list = network.btAdapter.devices.values.slice()
		list.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""))
		return list
	}

	// ---- lifecycle ----------------------------------------------------------

	Timer {
		id: errorTimer
		interval: 4000
		onTriggered: network.error = ""
	}

	onOpenChanged: {
		if (open) {
			error = ""
			pendingNetwork = null
			tab = 0
			wifiList.currentIndex = 0
			btList.currentIndex = 0
			if (wifiDevice) wifiDevice.scannerEnabled = true
			wifiList.forceActiveFocus()
		} else {
			if (wifiDevice) wifiDevice.scannerEnabled = false
			if (btAdapter) btAdapter.discovering = false
		}
	}

	onTabChanged: {
		error = ""
		if (tab === 0) {
			wifiList.forceActiveFocus()
			if (btAdapter) btAdapter.discovering = false
		} else {
			btList.forceActiveFocus()
			if (btAdapter) btAdapter.discovering = true
		}
	}

	// ---- wifi actions -------------------------------------------------------

	function activate(net) {
		if (!net) return
		error = ""
		if (net.connected) {
			net.disconnect()
		} else if (net.known || net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe) {
			net.connect()
		} else {
			pendingNetwork = net
			password.text = ""
			password.forceActiveFocus()
		}
	}

	function submitPassword() {
		if (!pendingNetwork) return
		pendingNetwork.connectWithPsk(password.text)
		pendingNetwork = null
		wifiList.forceActiveFocus()
	}

	function signalGlyph(strength) {
		if (strength >= 0.75) return "▂▄▆█"
		if (strength >= 0.5) return "▂▄▆ "
		if (strength >= 0.25) return "▂▄  "
		return "▂   "
	}

	function statusLabel(net) {
		if (net.state === ConnectionState.Connecting) return "Connecting…"
		if (net.state === ConnectionState.Disconnecting) return "Disconnecting…"
		if (net.connected) return "Connected"
		if (net.known) return "Saved"
		return ""
	}

	// ---- bluetooth actions --------------------------------------------------

	function activateBt(dev) {
		if (!dev) return
		if (dev.connected) dev.disconnect()
		else if (dev.paired) dev.connect()
		else dev.pair()
	}

	// ---- header -------------------------------------------------------------

	Row {
		width: network.innerWidth
		height: 30
		spacing: 8

		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: network.tab === 0 ? "Network" : "Bluetooth"
			color: network.theme.text
			font.pixelSize: 15
			font.bold: true
		}

		Text {
			anchors.verticalCenter: parent.verticalCenter
			visible: network.tab === 0 && network.wifiDevice ? network.wifiDevice.scannerEnabled : false
			text: "scanning…"
			color: network.theme.dim
			font.pixelSize: 11
		}

		Item { width: 1; height: 1 }

		// Switch: Wi-Fi on tab 0, Bluetooth on tab 1.
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 36
			height: 20
			radius: 10
			property bool on: network.tab === 0
				? Networking.wifiEnabled
				: (network.btAdapter ? network.btAdapter.enabled : false)
			color: on ? network.theme.accent : network.theme.buttonBg

			Rectangle {
				width: 16
				height: 16
				radius: 8
				y: 2
				x: parent.on ? 18 : 2
				color: "#1a1b26"

				Behavior on x {
					NumberAnimation { duration: 120 }
				}
			}

			MouseArea {
				anchors.fill: parent
				onClicked: {
					if (network.tab === 0) Networking.wifiEnabled = !Networking.wifiEnabled
					else if (network.btAdapter) network.btAdapter.enabled = !network.btAdapter.enabled
				}
			}
		}
	}

	// ---- tabs ---------------------------------------------------------------

	Row {
		width: network.innerWidth
		height: 26
		spacing: 6

		Repeater {
			model: ["Wi-Fi", "Bluetooth"]

			delegate: Rectangle {
				id: tabButton
				required property int index
				required property var modelData

				width: 84
				height: 26
				radius: 13
				color: network.tab === index ? network.theme.accent : network.theme.buttonBg

				Text {
					anchors.centerIn: parent
					text: tabButton.modelData
					color: network.tab === tabButton.index ? "#11111b" : network.theme.text
					font.pixelSize: 11
				}

				MouseArea {
					anchors.fill: parent
					onClicked: network.tab = tabButton.index
				}
			}
		}
	}

	// ---- content ------------------------------------------------------------

	Item {
		width: network.innerWidth
		height: network.innerHeight - 30 - 26 - 20

		// ================= wifi =================
		Column {
			id: wifiPage
			anchors.fill: parent
			spacing: 10
			visible: network.tab === 0

			Rectangle {
				id: connectedCard
				width: parent.width
				height: 56
				radius: 10
				color: network.theme.inputBg
				visible: network.connectedNetwork !== null

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 2

					Text {
						text: network.connectedNetwork ? network.connectedNetwork.name : ""
						color: network.theme.text
						font.pixelSize: 14
						font.bold: true
					}

					Text {
						text: network.wifiDevice && network.wifiDevice.connected ? "Connected" : "Connecting…"
						color: network.theme.accent
						font.pixelSize: 11
					}
				}

				Rectangle {
					anchors.right: parent.right
					anchors.rightMargin: 10
					anchors.verticalCenter: parent.verticalCenter
					width: 82
					height: 26
					radius: 13
					color: network.theme.buttonBg

					Text {
						anchors.centerIn: parent
						text: "Disconnect"
						color: network.theme.text
						font.pixelSize: 11
					}

					MouseArea {
						anchors.fill: parent
						onClicked: if (network.connectedNetwork) network.connectedNetwork.disconnect()
					}
				}
			}

			Text {
				text: "AVAILABLE NETWORKS"
				color: network.theme.dim
				font.pixelSize: 10
				font.letterSpacing: 1
			}

			ListView {
				id: wifiList
				width: wifiPage.width
				height: wifiPage.height
					- (network.connectedNetwork !== null ? 56 + 10 : 0)
					- 18 - 10
					- (network.wiredDevice !== null ? 30 + 10 : 0)
					- (network.pendingNetwork !== null ? 40 + 10 : 0)
					- (network.error.length > 0 ? 16 + 10 : 0)

				model: network.networks
				clip: true
				spacing: 2

				Keys.onPressed: event => {
					if (event.key === Qt.Key_Up) {
						wifiList.currentIndex = Math.max(0, wifiList.currentIndex - 1);
						event.accepted = true;
					} else if (event.key === Qt.Key_Down) {
						wifiList.currentIndex = Math.min(wifiList.count - 1, wifiList.currentIndex + 1);
						event.accepted = true;
					} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
						network.activate(network.networks[wifiList.currentIndex]);
						event.accepted = true;
					} else if (event.key === Qt.Key_Tab) {
						network.tab = 1;
						event.accepted = true;
					}
				}

				delegate: Rectangle {
					id: entry
					required property int index
					required property var modelData

					width: wifiList.width
					height: 40
					radius: 8
					color: (index === wifiList.currentIndex || hover.containsMouse) ? network.theme.buttonBg : "transparent"

					Connections {
						target: entry.modelData
						function onConnectionFailed(reason) {
							network.error = ConnectionFailReason.toString(reason);
							errorTimer.restart();
						}
					}

					Text {
						id: signalBars
						anchors.left: parent.left
						anchors.leftMargin: 10
						anchors.verticalCenter: parent.verticalCenter
						width: 42
						text: network.signalGlyph(entry.modelData.signalStrength)
						font.family: "JetBrains Mono"
						font.pixelSize: 11
						color: entry.modelData.connected ? network.theme.accent : network.theme.dim
					}

					Text {
						anchors.left: signalBars.right
						anchors.leftMargin: 4
						anchors.right: lockGlyph.left
						anchors.rightMargin: 8
						anchors.verticalCenter: parent.verticalCenter
						text: entry.modelData.name || "(hidden)"
						color: network.theme.text
						font.pixelSize: 14
						elide: Text.ElideRight
					}

					Text {
						id: lockGlyph
						anchors.right: statusText.left
						anchors.rightMargin: 8
						anchors.verticalCenter: parent.verticalCenter
						visible: entry.modelData.security !== WifiSecurityType.Open
						text: "\uf023"
						font.family: "0xProto Nerd Font Mono"
						font.pixelSize: 10
						color: network.theme.dim
					}

					Text {
						id: statusText
						anchors.right: parent.right
						anchors.rightMargin: 12
						anchors.verticalCenter: parent.verticalCenter
						text: network.statusLabel(entry.modelData)
						color: entry.modelData.connected ? network.theme.accent : network.theme.dim
						font.pixelSize: 11
					}

					MouseArea {
						id: hover
						anchors.fill: parent
						hoverEnabled: true
						onEntered: wifiList.currentIndex = entry.index
						onClicked: network.activate(entry.modelData)
					}
				}

				Text {
					anchors.centerIn: parent
					visible: network.networks.length === 0
					text: network.wifiDevice ? "No networks found" : "No wifi device"
					color: network.theme.dim
					font.pixelSize: 14
				}
			}

			Rectangle {
				id: wiredRow
				width: parent.width
				height: network.wiredDevice !== null ? 30 : 0
				visible: network.wiredDevice !== null
				color: "transparent"

				Text {
					anchors.left: parent.left
					anchors.leftMargin: 10
					anchors.verticalCenter: parent.verticalCenter
					text: "\uf6ff  Wired"
					font.family: "0xProto Nerd Font Mono"
					color: network.theme.text
					font.pixelSize: 12
				}

				Text {
					anchors.right: parent.right
					anchors.rightMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					text: network.wiredDevice && network.wiredDevice.connected ? "Connected" : "Disconnected"
					color: network.wiredDevice && network.wiredDevice.connected ? network.theme.accent : network.theme.dim
					font.pixelSize: 11
				}
			}

			Rectangle {
				id: passwordBox
				width: parent.width
				height: 40
				radius: 8
				color: network.theme.inputBg
				border.color: password.activeFocus ? network.theme.accent : network.theme.border
				border.width: 1
				visible: network.pendingNetwork !== null

				TextInput {
					id: password
					anchors.fill: parent
					anchors.leftMargin: 10
					anchors.rightMargin: 10
					verticalAlignment: TextInput.AlignVCenter
					echoMode: TextInput.Password
					color: network.theme.text
					font.pixelSize: 14
					selectionColor: network.theme.accent

					Keys.onPressed: event => {
						if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
							network.submitPassword();
							event.accepted = true;
						} else if (event.key === Qt.Key_Escape) {
							network.pendingNetwork = null;
							wifiList.forceActiveFocus();
							event.accepted = true;
						}
					}
				}

				Text {
					anchors.fill: parent
					anchors.leftMargin: 10
					verticalAlignment: Text.AlignVCenter
					visible: password.text.length === 0
					text: "Password for " + (network.pendingNetwork ? network.pendingNetwork.name : "")
					color: network.theme.dim
					font.pixelSize: 14
				}
			}

			Text {
				id: errorText
				width: parent.width
				text: network.error
				visible: text.length > 0
				color: "#f7768e"
				font.pixelSize: 12
			}
		}

		// ================= bluetooth =================
		Column {
			id: btPage
			anchors.fill: parent
			spacing: 10
			visible: network.tab === 1

			Rectangle {
				id: btAdapterCard
				width: parent.width
				height: 56
				radius: 10
				color: network.theme.inputBg
				visible: network.btAdapter !== null

				Column {
					anchors.left: parent.left
					anchors.leftMargin: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 2

					Text {
						text: network.btAdapter ? (network.btAdapter.name || "Bluetooth adapter") : ""
						color: network.theme.text
						font.pixelSize: 14
						font.bold: true
					}

					Text {
						text: network.btAdapter && network.btAdapter.enabled
							? (network.btAdapter.discovering ? "Discovering devices…" : "On")
							: "Off"
						color: network.btAdapter && network.btAdapter.enabled ? network.theme.accent : network.theme.dim
						font.pixelSize: 11
					}
				}
			}

			Text {
				text: "DEVICES"
				color: network.theme.dim
				font.pixelSize: 10
				font.letterSpacing: 1
			}

			ListView {
				id: btList
				width: btPage.width
				height: btPage.height - (network.btAdapter !== null ? 56 + 10 : 0) - 18 - 10

				model: network.btDevices
				clip: true
				spacing: 2

				Keys.onPressed: event => {
					if (event.key === Qt.Key_Up) {
						btList.currentIndex = Math.max(0, btList.currentIndex - 1);
						event.accepted = true;
					} else if (event.key === Qt.Key_Down) {
						btList.currentIndex = Math.min(btList.count - 1, btList.currentIndex + 1);
						event.accepted = true;
					} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
						network.activateBt(network.btDevices[btList.currentIndex]);
						event.accepted = true;
					} else if (event.key === Qt.Key_Tab) {
						network.tab = 0;
						event.accepted = true;
					}
				}

				delegate: Rectangle {
					id: btEntry
					required property int index
					required property var modelData

					width: btList.width
					height: 40
					radius: 8
					color: (index === btList.currentIndex || btHover.containsMouse) ? network.theme.buttonBg : "transparent"

					Text {
						id: btGlyph
						anchors.left: parent.left
						anchors.leftMargin: 10
						anchors.verticalCenter: parent.verticalCenter
						width: 20
						text: "\uf293"
						font.family: "0xProto Nerd Font Mono"
						font.pixelSize: 14
						color: btEntry.modelData.connected ? network.theme.accent : network.theme.dim
					}

					Text {
						anchors.left: btGlyph.right
						anchors.leftMargin: 6
						anchors.right: btStatus.left
						anchors.rightMargin: 8
						anchors.verticalCenter: parent.verticalCenter
						text: btEntry.modelData.name || "Unknown device"
						color: network.theme.text
						font.pixelSize: 14
						elide: Text.ElideRight
					}

					Text {
						id: btStatus
						anchors.right: parent.right
						anchors.rightMargin: 12
						anchors.verticalCenter: parent.verticalCenter
						text: {
							if (btEntry.modelData.pairing) return "Pairing…"
							if (btEntry.modelData.connected) return btEntry.modelData.batteryAvailable
								? "Connected · " + Math.round(btEntry.modelData.battery * 100) + "%"
								: "Connected"
							if (btEntry.modelData.paired) return "Paired"
							return ""
						}
						color: btEntry.modelData.connected ? network.theme.accent : network.theme.dim
						font.pixelSize: 11
					}

					MouseArea {
						id: btHover
						anchors.fill: parent
						hoverEnabled: true
						onEntered: btList.currentIndex = btEntry.index
						onClicked: network.activateBt(btEntry.modelData)
					}
				}

				Text {
					anchors.centerIn: parent
					visible: network.btDevices.length === 0
					text: network.btAdapter ? "No devices found" : "No bluetooth adapter"
					color: network.theme.dim
					font.pixelSize: 14
				}
			}
		}
	}
}
