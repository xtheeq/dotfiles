import QtQuick
import Quickshell
import Quickshell.Networking
import "../components"

Popup {
	id: network
	cardWidth: 460
	cardHeight: 540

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

	Timer {
		id: errorTimer
		interval: 4000
		onTriggered: network.error = ""
	}

	onOpenChanged: {
		if (open) {
			error = ""
			pendingNetwork = null
			list.currentIndex = 0
			if (wifiDevice) wifiDevice.scannerEnabled = true
			list.forceActiveFocus()
		} else {
			if (wifiDevice) wifiDevice.scannerEnabled = false
		}
	}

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
		list.forceActiveFocus()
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

	// ---- header -------------------------------------------------------------

	Row {
		width: network.innerWidth
		height: 30
		spacing: 8

		Text {
			anchors.verticalCenter: parent.verticalCenter
			text: "Network"
			color: network.theme.text
			font.pixelSize: 15
			font.bold: true
		}

		Text {
			anchors.verticalCenter: parent.verticalCenter
			visible: network.wifiDevice ? network.wifiDevice.scannerEnabled : false
			text: "scanning…"
			color: network.theme.dim
			font.pixelSize: 11
		}

		Item { width: 1; height: 1 }

		// Wi-Fi switch
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 36
			height: 20
			radius: 10
			color: Networking.wifiEnabled ? network.theme.accent : network.theme.buttonBg

			Rectangle {
				width: 16
				height: 16
				radius: 8
				y: 2
				x: Networking.wifiEnabled ? 18 : 2
				color: "#1a1b26"

				Behavior on x {
					NumberAnimation { duration: 120 }
				}
			}

			MouseArea {
				anchors.fill: parent
				onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
			}
		}
	}

	// ---- current connection card --------------------------------------------

	Rectangle {
		id: connectedCard
		width: network.innerWidth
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

	// ---- section label -------------------------------------------------------

	Text {
		text: "AVAILABLE NETWORKS"
		color: network.theme.dim
		font.pixelSize: 10
		font.letterSpacing: 1
	}

	// ---- network list --------------------------------------------------------

	ListView {
		id: list
		width: network.innerWidth
		height: network.innerHeight - 30 - 18 - 14 - 2 * 10
			- (connectedCard.visible ? 56 + 10 : 0)
			- (network.wiredDevice !== null ? 30 + 10 : 0)
			- (passwordBox.visible ? 40 + 10 : 0)
			- (errorText.visible ? 16 + 10 : 0)

		model: network.networks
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
				network.activate(network.networks[list.currentIndex]);
				event.accepted = true;
			}
		}

		delegate: Rectangle {
			id: entry
			required property int index
			required property var modelData

			width: list.width
			height: 40
			radius: 8
			color: (index === list.currentIndex || hover.containsMouse) ? network.theme.buttonBg : "transparent"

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
				id: nameText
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
				onEntered: list.currentIndex = entry.index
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

	// ---- wired row -----------------------------------------------------------

	Rectangle {
		width: network.innerWidth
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

	// ---- password prompt -----------------------------------------------------

	Rectangle {
		id: passwordBox
		width: network.innerWidth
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
					list.forceActiveFocus();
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

	// ---- error + footer ------------------------------------------------------

	Text {
		id: errorText
		width: network.innerWidth
		text: network.error
		visible: text.length > 0
		color: "#f7768e"
		font.pixelSize: 12
	}

	Text {
		width: network.innerWidth
		text: "↑↓ navigate · Enter connect · Esc close"
		color: network.theme.dim
		font.pixelSize: 10
	}
}
