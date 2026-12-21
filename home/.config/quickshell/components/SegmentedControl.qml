import QtQuick

// Exclusive choice on one row. `model` is a list of strings or { label, value }.
Item {
	id: control

	property var model: []
	property int currentIndex: 0
	signal selected(int index)

	implicitHeight: Theme.controlHeight
	activeFocusOnTab: true

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Left) {
			control.currentIndex = Math.max(0, control.currentIndex - 1);
			control.selected(control.currentIndex);
			event.accepted = true;
		} else if (event.key === Qt.Key_Right) {
			control.currentIndex = Math.min(control.model.length - 1, control.currentIndex + 1);
			control.selected(control.currentIndex);
			event.accepted = true;
		}
	}

	Rectangle {
		anchors.fill: parent
		radius: Theme.radiusMd
		color: Theme.layer1
		border.width: 1
		border.color: Theme.borderMuted

		Row {
			anchors.fill: parent
			anchors.margins: 2
			spacing: 2

			Repeater {
				model: control.model

				delegate: Rectangle {
					id: segment
					required property int index
					required property var modelData

					width: (parent.width - (control.model.length - 1) * 2) / Math.max(1, control.model.length)
					height: parent.height
					radius: Theme.radiusSm
					color: index === control.currentIndex ? Theme.layer3 : "transparent"

					Behavior on color {
						ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
					}

					Text {
						anchors.centerIn: parent
						text: typeof segment.modelData === "string" ? segment.modelData : (segment.modelData.label || "")
						font.family: Theme.fontUi
						font.pixelSize: Theme.fontSizeBody
						font.weight: segment.index === control.currentIndex ? Theme.fontWeightMedium : Theme.fontWeightRegular
						color: segment.index === control.currentIndex ? Theme.textBase : Theme.textMuted
					}

					MouseArea {
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: {
							control.forceActiveFocus();
							control.currentIndex = segment.index;
							control.selected(segment.index);
						}
					}
				}
			}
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
}
