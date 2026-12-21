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

	implicitHeight: Theme.rowHeight
	function takeFocus() {
		input.forceActiveFocus();
	}

	Rectangle {
		anchors.fill: parent
		radius: Theme.radiusMd
		color: Theme.bgDeep
		border.width: input.activeFocus ? 2 : 1
		border.color: input.activeFocus ? Theme.borderFocus : Theme.borderBase

		Behavior on border.color {
			ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}

		Text {
			id: glyph
			visible: field.leadingGlyph.length > 0
			anchors.left: parent.left
			anchors.leftMargin: Theme.space3
			anchors.verticalCenter: parent.verticalCenter
			text: field.leadingGlyph
			font.family: Theme.fontIcon
			font.pixelSize: Theme.fontSizeBody
			color: Theme.iconMuted
		}

		TextInput {
			id: input
			anchors.fill: parent
			anchors.leftMargin: field.leadingGlyph.length > 0 ? Theme.space3 + glyph.width + Theme.space2 : Theme.space3
			anchors.rightMargin: Theme.space3
			verticalAlignment: TextInput.AlignVCenter
			color: Theme.textBase
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeLarge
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
			font.pixelSize: Theme.fontSizeLarge
			color: Theme.textFaint
		}
	}
}
