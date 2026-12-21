import QtQuick

// Push button. kind: "primary" | "secondary" | "ghost" | "danger".
Item {
	id: control

	property string text: ""
	property string glyph: ""
	property string kind: "secondary"
	property bool compact: false
	signal clicked()

	implicitWidth: row.implicitWidth + (compact ? Theme.space2 : Theme.space2Half) * 2
	implicitHeight: compact ? Theme.controlHeightSmall : Theme.controlHeight
	opacity: enabled ? 1 : 0.4
	activeFocusOnTab: true

	Accessible.role: Accessible.Button
	Accessible.name: control.text
	Accessible.onPressAction: control.clicked()

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
			control.clicked();
			event.accepted = true;
		}
	}

	Rectangle {
		id: surface
		anchors.fill: parent
		radius: Theme.radiusMd
		color: {
			if (control.kind === "primary") return hover.containsMouse ? Qt.lighter(Theme.bgAccent, 1.12) : Theme.bgAccent
			if (control.kind === "danger") return hover.containsMouse ? Theme.dangerBg : "transparent"
			if (control.kind === "ghost") return hover.containsMouse ? Theme.hover : "transparent"
			return hover.containsMouse ? Theme.layer3 : Theme.layer2
		}

		Behavior on color {
			ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
		}

		Row {
			id: row
			anchors.centerIn: parent
			spacing: Theme.space1

			Text {
				visible: control.glyph.length > 0
				anchors.verticalCenter: parent.verticalCenter
				text: control.glyph
				font.family: Theme.fontIcon
				font.pixelSize: Theme.fontSizeBody
				color: control.kind === "primary" ? Theme.onAccent : control.kind === "danger" ? Theme.danger : Theme.textBase
			}

			Text {
				visible: control.text.length > 0
				anchors.verticalCenter: parent.verticalCenter
				text: control.text
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeBody
				font.weight: Theme.fontWeightMedium
				color: control.kind === "primary" ? Theme.onAccent : control.kind === "danger" ? Theme.danger : Theme.textBase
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
