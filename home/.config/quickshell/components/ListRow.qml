import QtQuick

// A list row's surface: hover and selection fills, with a padded content area.
Rectangle {
	id: row

	property bool selected: false
	property bool interactive: true
	default property alias content: inner.data

	implicitHeight: Theme.navHeight
	radius: Theme.radiusMd
	color: selected ? Theme.selection : interactive && hover.hovered ? Theme.hover : "transparent"

	Behavior on color {
		ColorAnimation { duration: Theme.motionFast; easing.type: Theme.easeStandard }
	}

	Item {
		id: inner
		anchors.fill: parent
		anchors.leftMargin: Theme.space2
		anchors.rightMargin: Theme.space2
	}

	HoverHandler {
		id: hover
		enabled: row.interactive
	}
}
