import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "components"
import "panels"
import "lock"

ShellRoot {
	id: root

	// Panels are created only while open and unloaded again when closed, so
	// their QML trees and service imports don't sit in memory at startup.
	component LazyPanel: LazyLoader {
		id: loader
		property bool open: false
		active: open
		onItemChanged: if (item) item.open = open
		Connections {
			target: loader.item
			function onOpenChanged() {
				if (loader.item && !loader.item.open) loader.open = false;
			}
		}
	}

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

	// Drop a notification from our arrays. Also called when the sender closes it
	// (e.g. OpenCode removes an answered/seen request), so no destroyed
	// Notification is left in a Repeater model.
	function removeNotification(n) {
		root.toasts = root.toasts.filter(x => x !== n)
		root.notifications = root.notifications.filter(x => x !== n)
	}

	function addNotification(n) {
		n.tracked = true
		n.closed.connect(() => root.removeNotification(n))
		root.notifications = [n].concat(root.notifications).slice(0, 50)
		if (!root.dnd) root.toasts = [n].concat(root.toasts).slice(0, 3)
	}

	function removeToast(n) {
		root.toasts = root.toasts.filter(x => x !== n)
	}

	function dismissNotification(n) {
		root.removeNotification(n)
		n.dismiss()
	}

	function clearNotifications() {
		const list = root.notifications.slice()
		root.notifications = []
		root.toasts = []
		for (const n of list) n.dismiss()
	}

	function invokeAction(n, action) {
		root.removeNotification(n)
		action.invoke()
	}

	// The notification spec's special "default" action is for clicking the
	// notification body; senders such as OpenCode/rune-notify send it with an
	// empty label. Hide it and any other label-less action so they don't render
	// as blank buttons.
	function visibleActions(actions) {
		return (actions || []).filter(a => a.identifier !== "default" && a.text && a.text.trim().length > 0)
	}

	NotificationServer {
		id: notifServer
		keepOnReload: true
		actionsSupported: true
		bodyMarkupSupported: true
		imageSupported: true

		onNotification: n => root.addNotification(n)
	}

	LazyPanel {
		id: launcher
		Launcher {
			theme: root.theme
		}
	}

	LazyPanel {
		id: session
		SessionMenu {
			theme: root.theme
			onLockRequested: lockScreen.locked = true
		}
	}

	LazyPanel {
		id: clipboard
		ClipboardMenu {
			theme: root.theme
		}
	}

	LazyPanel {
		id: network
		NetworkMenu {
			theme: root.theme
		}
	}

	LazyPanel {
		id: controlCenter
		ControlCenter {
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
	}

	LazyPanel {
		id: center
		NotificationCenter {
			theme: root.theme
			notifications: root.notifications
			dnd: root.dnd

			onDismissRequested: n => root.dismissNotification(n)
			onClearRequested: root.clearNotifications()
			onActionInvoked: (n, a) => root.invokeAction(n, a)
			onDndToggled: root.dnd = !root.dnd
		}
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
