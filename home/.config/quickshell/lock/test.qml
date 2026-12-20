import QtQuick
import Quickshell
import Quickshell.Wayland

// Safe harness: the lock UI in an overlay window, without locking the
// session. Run with: qs -p ~/.config/quickshell/lock/test.qml
ShellRoot {
	PanelWindow {
		anchors {
			top: true
			left: true
			bottom: true
			right: true
		}

		focusable: true
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

		LockSurface {
			anchors.fill: parent
		}
	}
}
