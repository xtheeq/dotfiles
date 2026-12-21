import QtQuick

// Compact metric tile used by the control center (CPU / memory / temperature).
Rectangle {
	id: chip

	property string label: ""
	property string valueText: ""
	property real fraction: 0

	property color accent: "#7aa2f7"
	property color trackColor: "#313244"
	property color textColor: "#c0caf5"
	property color dimColor: "#7f849c"

	implicitHeight: 50
	radius: 10
	color: "transparent"
	border.width: 1

	Text {
		id: labelText
		anchors.left: parent.left
		anchors.leftMargin: 10
		anchors.top: parent.top
		anchors.topMargin: 6
		text: chip.label
		color: chip.dimColor
		font.pixelSize: 9
		font.letterSpacing: 0.8
	}

	Text {
		anchors.left: parent.left
		anchors.leftMargin: 10
		anchors.right: parent.right
		anchors.rightMargin: 10
		anchors.top: labelText.bottom
		anchors.topMargin: 1
		text: chip.valueText
		color: chip.textColor
		font.pixelSize: 12
		font.bold: true
		font.family: "JetBrains Mono"
		elide: Text.ElideRight
	}

	Rectangle {
		anchors.left: parent.left
		anchors.right: parent.right
		anchors.bottom: parent.bottom
		anchors.leftMargin: 10
		anchors.rightMargin: 10
		anchors.bottomMargin: 8
		height: 3
		radius: 1.5
		color: chip.trackColor

		Rectangle {
			width: Math.max(0, Math.min(1, chip.fraction)) * parent.width
			height: parent.height
			radius: 1.5
			color: chip.accent
		}
	}
}
