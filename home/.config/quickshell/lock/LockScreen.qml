import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
	id: lockScreen

	property bool locked: false
	signal unlocked()

	WlSessionLock {
		id: lock
		locked: lockScreen.locked

		WlSessionLockSurface {
			LockSurface {
				anchors.fill: parent

				onUnlocked: {
					// Unlock before doing anything else, or the compositor keeps
					// showing a fallback lock that can't be interacted with.
					lockScreen.locked = false;
					lockScreen.unlocked();
				}
			}
		}
	}
}
