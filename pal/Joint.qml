import QtQuick

Item {
    id: j
    property real a: 0; property real ox; property real oy; property real ys: 1
    transform: [Scale { origin.y: j.oy; yScale: j.ys }, Rotation { origin.x: j.ox; origin.y: j.oy; angle: j.a }]
}
