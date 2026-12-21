import QtQuick

// Compact switch, 32 x 18 track with a 14 pt thumb.
Item {
	id: control

	property bool checked: false
	property string label: ""
	signal toggled(bool checked)

	implicitWidth: 32
	implicitHeight: 18
	activeFocusOnTab: true

	Accessible.role: Accessible.CheckBox
	Accessible.name: control.label
	Accessible.checked: control.checked
	Accessible.onToggleAction: control.toggle()

	function toggle() {
		control.checked = !control.checked;
		control.toggled(control.checked);
	}

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
			control.toggle();
			event.accepted = true;
		}
	}

	Rectangle {
		id: track
		anchors.fill: parent
		radius: height / 2
		color: control.checked ? Theme.bgAccent : Theme.layer3
		border.width: 1
		border.color: control.checked ? "transparent" : Theme.borderBase

		Behavior on color {
			ColorAnimation { duration: Theme.motionControl; easing.type: Theme.easeStandard }
		}

		Rectangle {
			width: 14
			height: 14
			radius: 7
			y: 2
			x: control.checked ? parent.width - width - 2 : 2
			color: control.checked ? Theme.onAccent : Theme.textMuted

			Behavior on x {
				NumberAnimation { duration: Theme.motionControl; easing.type: Theme.easeEmphasized }
			}
		}
	}

	Rectangle {
		anchors.fill: parent
		anchors.margins: -3
		radius: height / 2
		color: "transparent"
		border.width: 1
		border.color: Theme.borderFocus
		visible: control.activeFocus
	}

	MouseArea {
		id: hover
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: {
			control.forceActiveFocus();
			control.toggle();
		}
	}
}
