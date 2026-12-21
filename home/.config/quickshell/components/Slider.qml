import QtQuick

// Minimal draggable slider used by the control center.
Item {
	id: slider

	property real value: 0
	property color accent: "#7aa2f7"
	property color trackColor: "#313244"

	signal moved(real v)
	signal committed(real v)

	implicitHeight: 16

	Rectangle {
		id: track
		anchors.verticalCenter: parent.verticalCenter
		width: parent.width
		height: 4
		radius: 2
		color: slider.trackColor

		Rectangle {
			width: Math.max(0, Math.min(1, slider.value)) * parent.width
			height: parent.height
			radius: 2
			color: slider.accent
		}
	}

	Rectangle {
		width: 12
		height: 12
		radius: 6
		color: slider.accent
		anchors.verticalCenter: parent.verticalCenter
		x: Math.max(0, Math.min(parent.width - width, slider.value * parent.width - width / 2))
	}

	MouseArea {
		id: area
		anchors.fill: parent

		function valueAt(x) {
			return Math.max(0, Math.min(1, x / slider.width))
		}

		onPressed: event => slider.moved(valueAt(event.x))
		onPositionChanged: event => {
			if (event.pressed) slider.moved(valueAt(event.x))
		}
		onReleased: event => slider.committed(valueAt(event.x))
	}
}
