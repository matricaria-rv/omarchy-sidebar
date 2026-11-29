pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "Pages.js" as Pages

ScrollView {
    id: switcher
    required property var controller
    visible: controller.config && controller.config.pages.length>1
    clip: true;focusPolicy:Qt.NoFocus;activeFocusOnTab:false
    contentHeight: 24
    contentWidth: buttons.implicitWidth
    Row {
        id: buttons
        spacing: 3
        Repeater {
            model: switcher.controller.config ? switcher.controller.config.pages : []
            delegate: Button {
                id:pageButton
                required property var modelData
                required property int index
                width: 25; height: 24; padding: 0;focusPolicy:Qt.NoFocus;activeFocusOnTab:false
                text: String(index+1)
                highlighted: switcher.controller.activePageId===modelData.id
                background:Rectangle {
                    radius:3
                    color:Qt.rgba(switcher.controller.accent.r,switcher.controller.accent.g,switcher.controller.accent.b,pageButton.highlighted?0.35:pageButton.hovered?0.15:0)
                    border.width:1;border.color:switcher.controller.foreground
                }
                contentItem:Text {text:pageButton.text;color:switcher.controller.foreground;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
                onClicked: switcher.controller.selectPage(modelData.id)
                ToolTip.visible: hovered; ToolTip.text: Pages.name(modelData)
            }
        }
    }
}
