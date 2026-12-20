import QtQuick
import Quickshell

// Safe harness: the lock UI in a normal floating window, without locking
// the session. Run with: qs -p ~/.config/quickshell/lock/test.qml
ShellRoot {
	FloatingWindow {
		width: 900
		height: 560

		LockSurface {
			anchors.fill: parent
		}
	}
}
