import QtQuick

// A small keyboard key, as used in hints and shortcuts.
Rectangle {
	id: keycap

	property string label: ""

	implicitWidth: Math.max(18, labelText.implicitWidth + 10)
	implicitHeight: 18
	radius: Theme.radiusSm
	color: Theme.layer2
	border.width: 1
	border.color: Theme.borderMuted

	Text {
		id: labelText
		anchors.centerIn: parent
		text: keycap.label
		font.family: Theme.fontUi
		font.pixelSize: 10
		font.weight: Theme.fontWeightMedium
		font.letterSpacing: 0.05
		color: Theme.textMuted
	}
}
