import QtQuick

// Centred "nothing here" message with an optional glyph.
Column {
	id: empty

	property string glyph: ""
	property string message: ""

	spacing: Theme.space2

	Text {
		anchors.horizontalCenter: parent.horizontalCenter
		visible: empty.glyph.length > 0
		text: empty.glyph
		font.family: Theme.fontIcon
		font.pixelSize: Theme.fontSizeHeadline
		color: Theme.iconFaint
	}

	Text {
		anchors.horizontalCenter: parent.horizontalCenter
		width: Math.min(implicitWidth, empty.width > 0 ? empty.width : implicitWidth)
		horizontalAlignment: Text.AlignHCenter
		wrapMode: Text.Wrap
		text: empty.message
		font.family: Theme.fontUi
		font.pixelSize: Theme.fontSizeBody
		color: Theme.textMuted
	}
}
