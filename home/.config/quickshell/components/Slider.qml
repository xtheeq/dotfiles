import QtQuick

// Draggable, keyboard-adjustable slider. `moved` fires while dragging,
// `committed` when the gesture or key press settles.
Item {
	id: slider

	property real value: 0
	property real step: 0.02
	property color accent: Theme.bgAccent
	property color trackColor: Theme.layer2
	property real dragValue: value

	signal moved(real v)
	signal committed(real v)

	readonly property bool dragging: area.pressed
	readonly property real shownValue: dragging ? dragValue : value

	implicitHeight: 24
	activeFocusOnTab: true

	Accessible.role: Accessible.Slider
	Accessible.name: "Slider"
	Accessible.onIncreaseAction: nudge(step)
	Accessible.onDecreaseAction: nudge(-step)

	onValueChanged: if (!dragging) dragValue = value

	function nudge(delta) {
		const v = Math.max(0, Math.min(1, shownValue + delta));
		slider.dragValue = v;
		slider.moved(v);
		slider.committed(v);
	}

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
			nudge(-step);
			event.accepted = true;
		} else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
			nudge(step);
			event.accepted = true;
		} else if (event.key === Qt.Key_Home) {
			slider.committed(0);
			event.accepted = true;
		} else if (event.key === Qt.Key_End) {
			slider.committed(1);
			event.accepted = true;
		}
	}

	Rectangle {
		id: track
		anchors.verticalCenter: parent.verticalCenter
		width: parent.width
		height: 4
		radius: 2
		color: slider.trackColor

		Rectangle {
			width: Math.max(0, Math.min(1, slider.shownValue)) * parent.width
			height: parent.height
			radius: 2
			color: slider.accent
		}
	}

	Rectangle {
		id: knob
		width: area.containsMouse || slider.activeFocus ? 14 : 12
		height: width
		radius: width / 2
		color: slider.accent
		anchors.verticalCenter: parent.verticalCenter
		x: Math.max(0, Math.min(parent.width - width, slider.shownValue * parent.width - width / 2))

		Behavior on width {
			NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}
	}

	Rectangle {
		anchors.fill: parent
		anchors.margins: -3
		radius: Theme.radiusSm + 3
		color: "transparent"
		border.width: 1
		border.color: Theme.borderFocus
		visible: slider.activeFocus
	}

	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor

		function valueAt(x) {
			return Math.max(0, Math.min(1, x / slider.width));
		}

		onPressed: event => {
			slider.forceActiveFocus();
			slider.dragValue = valueAt(event.x);
			slider.moved(slider.dragValue);
		}
		onPositionChanged: event => {
			if (!event.pressed) return;
			slider.dragValue = valueAt(event.x);
			slider.moved(slider.dragValue);
		}
		onReleased: event => slider.committed(valueAt(event.x))
	}
}
