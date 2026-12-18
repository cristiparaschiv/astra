// Astra splash after login (KSplashQML): the star on black, a thin crimson progress line.
// ksplash advances `stage`; Astra's shell sends the final stages (bridge: notifySplashReady).
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    color: "#070708"
    property int stage

    onStageChanged: {
        if (stage === 1) intro.running = true;
    }

    Item {
        id: mark
        anchors.centerIn: parent
        width: 96; height: 96
        opacity: 0
        scale: 0.9
        Rectangle { anchors.fill: parent; radius: 27; color: "#e2273c" }
        Shape {
            anchors.centerIn: parent
            width: 60; height: 60
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "#ffffff"; strokeColor: "transparent"
                startX: 30; startY: 0
                PathQuad { x: 60; y: 30; controlX: 37; controlY: 23 }
                PathQuad { x: 30; y: 60; controlX: 37; controlY: 37 }
                PathQuad { x: 0; y: 30; controlX: 23; controlY: 37 }
                PathQuad { x: 30; y: 0; controlX: 23; controlY: 23 }
            }
        }
    }

    Rectangle {   // progress
        anchors { top: mark.bottom; topMargin: 48; horizontalCenter: parent.horizontalCenter }
        width: 160; height: 3; radius: 2
        color: "#1f1f23"
        Rectangle {
            height: parent.height; radius: 2
            color: "#e2273c"
            width: parent.width * Math.min(1, root.stage / 6)
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: mark; property: "opacity"; to: 1; duration: 400 }
        NumberAnimation { target: mark; property: "scale"; to: 1; duration: 600; easing.type: Easing.OutCubic }
    }
}
