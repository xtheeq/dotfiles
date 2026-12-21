import QtQuick

// A whole-row toggle: label, optional detail, and a status dot at the end.
Item {
	id: row

	property string label: ""
	property string detail: ""
	property string glyph: ""
	property bool checked: false
	signal toggled(bool checked)

	implicitHeight: 36
	activeFocusOnTab: true

	Accessible.role: Accessible.CheckBox
	Accessible.name: row.label
	Accessible.checked: row.checked
	Accessible.onToggleAction: row.toggle()

	function toggle() {
		row.checked = !row.checked;
		row.toggled(row.checked);
	}

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
			row.toggle();
			event.accepted = true;
		}
	}

	Rectangle {
		anchors.fill: parent
		radius: Theme.radiusMd
		color: hover.hovered ? Theme.hover : "transparent"

		Behavior on color {
			ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}

		Row {
			anchors.left: parent.left
			anchors.leftMargin: Theme.space2
			anchors.verticalCenter: parent.verticalCenter
			spacing: Theme.space2

			Text {
				anchors.verticalCenter: parent.verticalCenter
				visible: row.glyph.length > 0
				text: row.glyph
				font.family: Theme.fontIcon
				font.pixelSize: Theme.fontSizeBody
				color: Theme.iconMuted
			}

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: row.label
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeLabel
				color: Theme.textBase
			}
		}

		Row {
			anchors.right: parent.right
			anchors.rightMargin: Theme.space2
			anchors.verticalCenter: parent.verticalCenter
			spacing: Theme.space2

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: row.detail
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeCaption
				color: Theme.textMuted
			}

			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: 8
				height: 8
				radius: 4
				color: row.checked ? Theme.bgAccent : "transparent"
				border.width: row.checked ? 0 : 1
				border.color: Theme.borderStrong

				Behavior on color {
					ColorAnimation { duration: Theme.motionControl; easing.type: Theme.easeStandard }
				}
			}
		}
	}

	Rectangle {
		anchors.fill: parent
		anchors.margins: -2
		radius: Theme.radiusMd + 2
		color: "transparent"
		border.width: 1
		border.color: Theme.borderFocus
		visible: row.activeFocus
	}

	MouseArea {
		id: hover
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: {
			row.forceActiveFocus();
			row.toggle();
		}
	}
}
