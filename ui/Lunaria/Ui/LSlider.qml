import QtQuick
import QtQuick.Controls.Basic as C

// Control-centre slider: 15px track, fill and 25px knob share the blue gradient,
// knob has a 4px #E8F1FF ring. `onDark` (default) uses the dark glass track.
C.Slider {
    id: root
    property bool onDark: true
    implicitHeight: Theme.size.sliderKnob
    implicitWidth: 315
    padding: 0

    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: Theme.size.sliderTrack
        radius: 52
        color: root.onDark ? Theme.colors.glassTrack : Theme.colors.buttonNeutral
        Rectangle {
            width: root.handle.x + root.handle.width
            height: parent.height
            radius: 52
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
        }
    }
    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: Theme.size.sliderKnob
        height: Theme.size.sliderKnob
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.colors.accentTop }
            GradientStop { position: 1; color: Theme.colors.accentBottom }
        }
        border.width: 4.2
        border.color: Theme.colors.knobStroke
    }
}
