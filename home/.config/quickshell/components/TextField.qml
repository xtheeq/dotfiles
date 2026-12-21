import QtQuick

// Single-line text field with an optional leading glyph.
Item {
	id: field

	property alias text: input.text
	property alias echoMode: input.echoMode
	property string placeholder: ""
	property string leadingGlyph: ""
	property bool clearOnEscape: false
	signal accepted()

	implicitHeight: Theme.controlHeight
	function takeFocus() {
		input.forceActiveFocus();
	}

	Rectangle {
		anchors.fill: parent
		radius: Theme.radiusMd
		color: Theme.layer2
		border.width: 1
		border.color: input.activeFocus ? Theme.borderFocus : Theme.borderMuted

		Behavior on border.color {
			ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}

		Text {
			id: glyph
			visible: field.leadingGlyph.length > 0
			anchors.left: parent.left
			anchors.leftMargin: Theme.space2
			anchors.verticalCenter: parent.verticalCenter
			text: field.leadingGlyph
			font.family: Theme.fontIcon
			font.pixelSize: Theme.fontSizeBody
			color: Theme.iconMuted
		}

		TextInput {
			id: input
			anchors.fill: parent
			anchors.leftMargin: field.leadingGlyph.length > 0 ? Theme.space2 + glyph.width + Theme.space1Half : Theme.space2
			anchors.rightMargin: Theme.space2
			verticalAlignment: TextInput.AlignVCenter
			color: Theme.textBase
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeLabel
			selectionColor: Theme.bgAccent
			selectedTextColor: Theme.onAccent
			selectByMouse: true

			onAccepted: field.accepted()

			Keys.onPressed: event => {
				if (event.key === Qt.Key_Escape && field.clearOnEscape) {
					input.text = "";
					event.accepted = true;
				}
			}
		}

		Text {
			anchors.fill: input
			verticalAlignment: Text.AlignVCenter
			visible: input.text.length === 0
			text: field.placeholder
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeLabel
			color: Theme.textFaint
		}
	}

	Rectangle {
		anchors.fill: parent
		anchors.margins: -2
		radius: Theme.radiusMd + 2
		color: "transparent"
		border.width: 1
		border.color: Theme.borderFocus
		visible: input.activeFocus
	}
}
