import QtQuick

// Quick-setting tile: glyph, title, one-line state.
Rectangle {
	id: tile

	property string title: ""
	property string subtitle: ""
	property string glyph: ""
	property bool active: false
	signal clicked()

	implicitHeight: 64
	radius: Theme.radiusLg
	color: active ? Theme.layer2 : Theme.layer1
	border.width: 1
	border.color: Theme.borderMuted

	Behavior on color {
		ColorAnimation { duration: Theme.motionControl; easing.type: Theme.easeStandard }
	}

	Column {
		anchors.left: parent.left
		anchors.leftMargin: Theme.space3
		anchors.right: parent.right
		anchors.rightMargin: Theme.space3
		anchors.verticalCenter: parent.verticalCenter
		spacing: Theme.spaceHalf

		Row {
			spacing: Theme.space1Half

			Text {
				anchors.verticalCenter: parent.verticalCenter
				visible: tile.glyph.length > 0
				text: tile.glyph
				font.family: Theme.fontIcon
				font.pixelSize: Theme.fontSizeBody
				color: Theme.iconBase
			}

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: tile.title
				font.family: Theme.fontUi
				font.pixelSize: Theme.fontSizeBody
				font.weight: Theme.fontWeightMedium
				color: Theme.textBase
			}
		}

		Text {
			width: parent.width
			text: tile.subtitle
			elide: Text.ElideRight
			font.family: Theme.fontUi
			font.pixelSize: Theme.fontSizeCaption
			color: Theme.textMuted
		}
	}

	// On-state dot: state, not an action, so it is a dot rather than an accent fill.
	Rectangle {
		visible: tile.active
		anchors.right: parent.right
		anchors.rightMargin: Theme.space3
		anchors.top: parent.top
		anchors.topMargin: Theme.space3
		width: 6
		height: 6
		radius: 3
		color: Theme.bgAccent
	}

	MouseArea {
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: tile.clicked()
	}
}
