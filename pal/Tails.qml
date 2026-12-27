import QtQuick
import "Looks.js" as K

// bunches, braids and buns: they swing late
Item {
    id: tl
    property var look
    property real sway: 0
    readonly property int h: look.hair
    readonly property var art: K.tail(look)
    readonly property var pv: K.tailPivot[h] || [147, 100]
    Joint { a: tl.sway * .9 + (tl.h === 2 || tl.h === 5 || tl.h === 6 ? 3 : 0); ox: tl.pv[0]; oy: tl.pv[1]; visible: !!tl.art; Part { d: tl.art } }
    Joint { a: tl.sway * .9 - 3; ox: 294 - tl.pv[0]; oy: tl.pv[1]; visible: !!tl.art && tl.h !== 3 && tl.h !== 8; Part { flip: true; d: tl.art } }
}
