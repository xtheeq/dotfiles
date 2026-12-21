import QtQuick

// Square icon-only button. `label` names it for accessibility.
Item {
	id: control

	property string glyph: ""
	property string label: ""
	property string kind: "ghost"
	property int size: Theme.iconButtonSize
	signal clicked()

	implicitWidth: size
	implicitHeight: size
	opacity: enabled ? 1 : 0.4
	activeFocusOnTab: true

	Accessible.role: Accessible.Button
	Accessible.name: control.label
	Accessible.onPressAction: control.clicked()

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
			control.clicked();
			event.accepted = true;
		}
	}

	Rectangle {
		anchors.fill: parent
		radius: Theme.radiusMd
		color: {
			if (control.kind === "primary") return hover.containsMouse ? Qt.lighter(Theme.bgAccent, 1.12) : Theme.bgAccent
			if (control.kind === "contrast") return Theme.bgIconButtonContrast
			return hover.containsMouse ? Theme.hover : "transparent"
		}
		border.width: control.kind === "ghost" ? 0 : 1
		border.color: Theme.borderBase

		Behavior on color {
			ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}

		Text {
			anchors.centerIn: parent
			text: control.glyph
			font.family: Theme.fontIcon
			font.pixelSize: Theme.iconSize
			color: control.kind === "primary" ? Theme.onAccent : control.kind === "contrast" ? Theme.iconInverse : hover.containsMouse ? Theme.textBase : Theme.textMuted
		}
	}

	Rectangle {
		anchors.fill: parent
		anchors.margins: -3
		radius: Theme.radiusMd + 3
		color: "transparent"
		border.width: 1
		border.color: Theme.borderFocus
		visible: control.activeFocus
	}

	MouseArea {
		id: hover
		anchors.fill: parent
		enabled: control.enabled
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: {
			control.forceActiveFocus();
			control.clicked();
		}
	}
}
