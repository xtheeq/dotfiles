import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import "../components"

Panel {
	id: network
	cardWidth: 400
	cardHeight: 560
	contentSpacing: Theme.space2Half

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
			Qt.callLater(() => password.takeFocus())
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

	PanelHeader {
		id: header
		width: network.innerWidth
		title: network.tab === 0 ? "Wi-Fi" : "Bluetooth"
		subtitle: network.tab === 0
			? (network.wifiDevice ? (network.connectedNetwork ? network.connectedNetwork.name : "Not connected") : "No Wi-Fi device")
			: (network.btAdapter ? (network.btAdapter.name || "Adapter") : "No adapter")

		Switch {
			anchors.verticalCenter: parent.verticalCenter
			checked: network.tab === 0
				? Networking.wifiEnabled
				: (network.btAdapter ? network.btAdapter.enabled : false)
			label: network.tab === 0 ? "Wi-Fi" : "Bluetooth"
			onToggled: {
				if (network.tab === 0) Networking.wifiEnabled = !Networking.wifiEnabled
				else if (network.btAdapter) network.btAdapter.enabled = !network.btAdapter.enabled
			}
		}
	}

	// ---- tabs ---------------------------------------------------------------

	Item {
		id: tabs
		width: network.innerWidth
		height: 30

		Row {
			anchors.fill: parent

			Repeater {
				model: ["Wi-Fi", "Bluetooth"]

				delegate: Item {
					id: tabButton
					required property int index
					required property var modelData

					width: tabs.width / 2
					height: tabs.height

					Text {
						anchors.centerIn: parent
						text: tabButton.modelData
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
						font.weight: tabButton.index === network.tab ? Theme.fontWeightMedium : Theme.fontWeightRegular
						color: tabButton.index === network.tab ? Theme.textBase : Theme.textMuted
					}

					MouseArea {
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: network.tab = tabButton.index
					}
				}
			}
		}

		Rectangle {
			y: parent.height - 2
			width: parent.width / 2
			height: 2
			radius: 1
			color: Theme.bgAccent
			x: network.tab * parent.width / 2

			Behavior on x {
				NumberAnimation { duration: Theme.motionControl; easing.type: Theme.easeEmphasized }
			}
		}

		Rectangle {
			anchors.bottom: parent.bottom
			width: parent.width
			height: 1
			color: Theme.borderMuted
		}
	}

	// ---- content ------------------------------------------------------------

	Item {
		width: network.innerWidth
		height: network.innerHeight - header.height - tabs.height - network.contentSpacing * 2

		// ================= wifi =================
		ColumnLayout {
			id: wifiPage
			anchors.fill: parent
			spacing: Theme.space2
			visible: network.tab === 0

			Rectangle {
				id: connectedCard
				Layout.fillWidth: true
				Layout.preferredHeight: 52
				radius: Theme.radiusMd
				color: Theme.layer2
				visible: network.connectedNetwork !== null

				Column {
					anchors.left: parent.left
					anchors.leftMargin: Theme.space2Half
					anchors.verticalCenter: parent.verticalCenter
					spacing: 1

					Text {
						text: network.connectedNetwork ? network.connectedNetwork.name : ""
						color: Theme.textBase
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeLabel
						font.weight: Theme.fontWeightMedium
					}

					Text {
						text: network.wifiDevice && network.wifiDevice.connected ? "Connected" : "Connecting…"
						color: Theme.textAccent
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
					}
				}

				IconButton {
					anchors.right: parent.right
					anchors.rightMargin: Theme.space1
					anchors.verticalCenter: parent.verticalCenter
					size: 28
					glyph: "\uf00d"
					label: "Disconnect"
					onClicked: if (network.connectedNetwork) network.connectedNetwork.disconnect()
				}
			}

			SectionLabel { text: "Available networks" }

			ListView {
				id: wifiList
				Layout.fillWidth: true
				Layout.fillHeight: true

				model: network.networks
				clip: true
				spacing: 1
				boundsBehavior: Flickable.StopAtBounds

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

				delegate: ListRow {
					id: entry
					required property int index
					required property var modelData

					width: wifiList.width
					height: 36
					selected: index === wifiList.currentIndex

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
						anchors.verticalCenter: parent.verticalCenter
						width: 34
						text: network.signalGlyph(entry.modelData.signalStrength)
						font.family: Theme.fontMono
						font.pixelSize: Theme.fontSizeCaption
						color: entry.modelData.connected ? Theme.textAccent : Theme.textFaint
					}

					Text {
						anchors.left: signalBars.right
						anchors.leftMargin: Theme.space1
						anchors.right: lockGlyph.left
						anchors.rightMargin: Theme.space2
						anchors.verticalCenter: parent.verticalCenter
						text: entry.modelData.name || "(hidden)"
						elide: Text.ElideRight
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeLabel
						color: Theme.textBase
					}

					Text {
						id: lockGlyph
						anchors.right: statusText.left
						anchors.rightMargin: Theme.space2
						anchors.verticalCenter: parent.verticalCenter
						visible: entry.modelData.security !== WifiSecurityType.Open
						text: "\uf023"
						font.family: Theme.fontIcon
						font.pixelSize: 9
						color: Theme.iconFaint
					}

					Text {
						id: statusText
						anchors.right: parent.right
						anchors.verticalCenter: parent.verticalCenter
						text: network.statusLabel(entry.modelData)
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
						color: entry.modelData.connected ? Theme.textAccent : Theme.textFaint
					}

					MouseArea {
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onEntered: wifiList.currentIndex = entry.index
						onClicked: network.activate(entry.modelData)
					}
				}

				EmptyState {
					anchors.centerIn: parent
					width: wifiList.width
					glyph: "\uf1eb"
					message: network.wifiDevice ? "No networks found" : "No Wi-Fi device"
					visible: network.networks.length === 0
				}
			}

			Item {
				id: wiredRow
				Layout.fillWidth: true
				Layout.preferredHeight: network.wiredDevice !== null ? 24 : 0
				visible: network.wiredDevice !== null

				Text {
					anchors.left: parent.left
					anchors.leftMargin: Theme.space2
					anchors.verticalCenter: parent.verticalCenter
					text: "\uf6ff  Wired"
					font.family: Theme.fontIcon
					color: Theme.textBase
					font.pixelSize: Theme.fontSizeBody
				}

				Text {
					anchors.right: parent.right
					anchors.rightMargin: Theme.space2
					anchors.verticalCenter: parent.verticalCenter
					text: network.wiredDevice && network.wiredDevice.connected ? "Connected" : "Disconnected"
					color: network.wiredDevice && network.wiredDevice.connected ? Theme.textAccent : Theme.textFaint
					font.family: Theme.fontUi
					font.pixelSize: Theme.fontSizeCaption
				}
			}

			TextField {
				id: password
				Layout.fillWidth: true
				visible: network.pendingNetwork !== null
				placeholder: "Password for " + (network.pendingNetwork ? network.pendingNetwork.name : "")
				leadingGlyph: "\uf023"
				echoMode: TextInput.Password
				onAccepted: network.submitPassword()

				Keys.onPressed: event => {
					if (event.key === Qt.Key_Escape) {
						network.pendingNetwork = null;
						wifiList.forceActiveFocus();
						event.accepted = true;
					}
				}
			}

			Text {
				id: errorText
				Layout.fillWidth: true
				text: network.error
				visible: text.length > 0
				color: Theme.danger
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				wrapMode: Text.Wrap
			}
		}

		// ================= bluetooth =================
		ColumnLayout {
			id: btPage
			anchors.fill: parent
			spacing: Theme.space2
			visible: network.tab === 1

			Rectangle {
				id: btAdapterCard
				Layout.fillWidth: true
				Layout.preferredHeight: 52
				radius: Theme.radiusMd
				color: Theme.layer2
				visible: network.btAdapter !== null

				Column {
					anchors.left: parent.left
					anchors.leftMargin: Theme.space2Half
					anchors.verticalCenter: parent.verticalCenter
					spacing: 1

					Text {
						text: network.btAdapter ? (network.btAdapter.name || "Bluetooth adapter") : ""
						color: Theme.textBase
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeLabel
						font.weight: Theme.fontWeightMedium
					}

					Text {
						text: network.btAdapter && network.btAdapter.enabled
							? (network.btAdapter.discovering ? "Discovering devices…" : "On")
							: "Off"
						color: network.btAdapter && network.btAdapter.enabled ? Theme.textAccent : Theme.textFaint
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
					}
				}
			}

			SectionLabel { text: "Devices" }

			ListView {
				id: btList
				Layout.fillWidth: true
				Layout.fillHeight: true

				model: network.btDevices
				clip: true
				spacing: 1
				boundsBehavior: Flickable.StopAtBounds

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

				delegate: ListRow {
					id: btEntry
					required property int index
					required property var modelData

					width: btList.width
					height: 36
					selected: index === btList.currentIndex

					Text {
						id: btGlyph
						anchors.left: parent.left
						anchors.verticalCenter: parent.verticalCenter
						width: 18
						text: "\uf293"
						font.family: Theme.fontIcon
						font.pixelSize: Theme.fontSizeLabel
						color: btEntry.modelData.connected ? Theme.textAccent : Theme.iconFaint
					}

					Text {
						anchors.left: btGlyph.right
						anchors.leftMargin: Theme.space1
						anchors.right: btStatus.left
						anchors.rightMargin: Theme.space2
						anchors.verticalCenter: parent.verticalCenter
						text: btEntry.modelData.name || "Unknown device"
						elide: Text.ElideRight
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeLabel
						color: Theme.textBase
					}

					Text {
						id: btStatus
						anchors.right: parent.right
						anchors.verticalCenter: parent.verticalCenter
						text: {
							if (btEntry.modelData.pairing) return "Pairing…"
							if (btEntry.modelData.connected) return btEntry.modelData.batteryAvailable
								? "Connected · " + Math.round(btEntry.modelData.battery * 100) + "%"
								: "Connected"
							if (btEntry.modelData.paired) return "Paired"
							return ""
						}
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeCaption
						color: btEntry.modelData.connected ? Theme.textAccent : Theme.textFaint
					}

					MouseArea {
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onEntered: btList.currentIndex = btEntry.index
						onClicked: network.activateBt(btEntry.modelData)
					}
				}

				EmptyState {
					anchors.centerIn: parent
					width: btList.width
					glyph: "\uf293"
					message: network.btAdapter ? "No devices found" : "No Bluetooth adapter"
					visible: network.btDevices.length === 0
				}
			}
		}
	}
}
