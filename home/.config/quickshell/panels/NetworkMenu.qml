import QtQuick
import Quickshell
import Quickshell.Networking
import "../components"

Popup {
	id: network
	cardWidth: 460
	cardHeight: 480

	readonly property var wifiDevice: {
		const devices = Networking.devices.values
		for (let i = 0; i < devices.length; i++)
			if (devices[i].type === DeviceType.Wifi)
				return devices[i]
		return null
	}

	readonly property var networks: {
		if (!network.wifiDevice) return []
		const list = network.wifiDevice.networks.values.slice()
		list.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
		return list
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
		if (strength >= 0.5) return "▂▄▆"
		if (strength >= 0.25) return "▂▄"
		return "▂"
	}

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

		Item { width: 1; height: 1 }

		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 76
			height: 26
			radius: 13
			color: Networking.wifiEnabled ? network.theme.accent : network.theme.buttonBg

			Text {
				anchors.centerIn: parent
				text: Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
				color: Networking.wifiEnabled ? "#11111b" : network.theme.text
				font.pixelSize: 11
			}

			MouseArea {
				anchors.fill: parent
				onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
			}
		}
	}

	ListView {
		id: list
		width: network.innerWidth
		height: network.innerHeight - 48 - (passwordBox.visible ? 46 : 0) - (errorText.visible ? 24 : 0)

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
			height: 38
			radius: 8
			color: index === list.currentIndex ? network.theme.buttonBg : "transparent"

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
				width: 36
				text: network.signalGlyph(entry.modelData.signalStrength)
				font.family: "JetBrains Mono"
				font.pixelSize: 11
				color: entry.modelData.connected ? network.theme.accent : network.theme.dim
			}

			Text {
				id: nameText
				anchors.left: signalBars.right
				anchors.leftMargin: 6
				anchors.right: statusText.left
				anchors.rightMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				text: entry.modelData.name || "(hidden)"
				color: network.theme.text
				font.pixelSize: 14
				elide: Text.ElideRight
			}

			Text {
				id: statusText
				anchors.right: parent.right
				anchors.rightMargin: 10
				anchors.verticalCenter: parent.verticalCenter
				font.family: "0xProto Nerd Font Mono"
				font.pixelSize: 12
				color: entry.modelData.connected ? network.theme.accent : network.theme.dim
				text: {
					if (entry.modelData.state === ConnectionState.Connecting) return "…"
					if (entry.modelData.connected) return "\uf00c"
					if (entry.modelData.security !== WifiSecurityType.Open) return "\uf023"
					return ""
				}
			}

			MouseArea {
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

	Rectangle {
		id: passwordBox
		width: network.innerWidth
		height: 40
		radius: 8
		color: network.theme.inputBg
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

	Text {
		id: errorText
		width: network.innerWidth
		text: network.error
		visible: text.length > 0
		color: "#f7768e"
		font.pixelSize: 12
	}
}
