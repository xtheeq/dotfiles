import QtQuick

// Panel title line: title and subtitle on the left, actions on the right.
Item {
	id: header

	property string title: ""
	property string subtitle: ""
	default property alias actions: actionRow.data

	implicitHeight: Math.max(titleColumn.implicitHeight, actionRow.implicitHeight, Theme.controlHeightSmall)

	Column {
		id: titleColumn
		anchors.left: parent.left
		anchors.verticalCenter: parent.verticalCenter
		spacing: Theme.spaceHalf

		Text {
			text: header.title
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeLarge
			font.weight: Theme.fontWeightBold
			font.letterSpacing: -0.1
			color: Theme.textBase
		}

		Text {
			visible: header.subtitle.length > 0
			text: header.subtitle
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textMuted
		}
	}

	Row {
		id: actionRow
		anchors.right: parent.right
		anchors.verticalCenter: parent.verticalCenter
		spacing: Theme.space2
	}
}
