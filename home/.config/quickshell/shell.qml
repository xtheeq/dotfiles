import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "components"
import "panels"
import "lock"

ShellRoot {
	id: root

	readonly property var theme: ({
		bg: "#1a1b26",
		card: "#1e1e2e",
		inputBg: "#11111b",
		border: "#414868",
		text: "#c0caf5",
		dim: "#7f849c",
		accent: "#7aa2f7",
		buttonBg: "#313244"
	})

	property bool dnd: false
	property var notifications: []
	property var toasts: []

	function addNotification(n) {
		n.tracked = true
		root.notifications = [n].concat(root.notifications).slice(0, 50)
		if (!root.dnd) root.toasts = [n].concat(root.toasts).slice(0, 3)
	}

	function removeToast(n) {
		root.toasts = root.toasts.filter(x => x !== n)
	}

	function dismissNotification(n) {
		root.toasts = root.toasts.filter(x => x !== n)
		root.notifications = root.notifications.filter(x => x !== n)
		n.dismiss()
	}

	function clearNotifications() {
		for (const n of root.notifications) n.dismiss()
		root.notifications = []
		root.toasts = []
	}

	function invokeAction(n, action) {
		root.toasts = root.toasts.filter(x => x !== n)
		root.notifications = root.notifications.filter(x => x !== n)
		action.invoke()
	}

	NotificationServer {
		id: notifServer
		keepOnReload: true
		actionsSupported: true
		bodyMarkupSupported: true
		imageSupported: true

		onNotification: n => root.addNotification(n)
	}

	Launcher {
		id: launcher
		theme: root.theme
	}

	SessionMenu {
		id: session
		theme: root.theme
		onLockRequested: lockScreen.locked = true
	}

	ClipboardMenu {
		id: clipboard
		theme: root.theme
	}

	NetworkMenu {
		id: network
		theme: root.theme
	}

	ControlCenter {
		id: controlCenter
		theme: root.theme
		dnd: root.dnd

		onDndToggled: root.dnd = !root.dnd
		onNetworkRequested: root.toggle(network)
		onLauncherRequested: root.toggle(launcher)
		onClipboardRequested: root.toggle(clipboard)
		onNotificationsRequested: root.toggle(center)
		onSessionRequested: root.toggle(session)
		onLockRequested: lockScreen.locked = true
	}

	NotificationCenter {
		id: center
		theme: root.theme
		notifications: root.notifications
		dnd: root.dnd

		onDismissRequested: n => root.dismissNotification(n)
		onClearRequested: root.clearNotifications()
		onActionInvoked: (n, a) => root.invokeAction(n, a)
		onDndToggled: root.dnd = !root.dnd
	}

	NotificationToasts {
		theme: root.theme
		notifications: root.toasts

		onDismissRequested: n => root.removeToast(n)
		onActionInvoked: (n, a) => root.invokeAction(n, a)
	}

	LockScreen {
		id: lockScreen
	}

	function closeAll() {
		launcher.open = false
		session.open = false
		clipboard.open = false
		network.open = false
		center.open = false
		controlCenter.open = false
	}

	function toggle(panel) {
		const wasOpen = panel.open
		closeAll()
		panel.open = !wasOpen
	}

	IpcHandler {
		target: "shell"

		function toggleLauncher(): void { root.toggle(launcher) }
		function toggleSession(): void { root.toggle(session) }
		function toggleClipboard(): void { root.toggle(clipboard) }
		function toggleNetwork(): void { root.toggle(network) }
		function toggleControlCenter(): void { root.toggle(controlCenter) }
		function toggleNotifications(): void { root.toggle(center) }
		function toggleDnd(): void { root.dnd = !root.dnd }
		function lock(): void { lockScreen.locked = true }
		function closeAll(): void { root.closeAll() }
	}
}
