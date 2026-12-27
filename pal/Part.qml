import QtQuick
import "Looks.js" as K

Image {
    property var d
    property bool flip: false
    visible: !!d; source: d ? K.uri(d.b, d.s, d.d) : ""
    smooth: true; mipmap: true; mirror: flip
    x: d ? (flip ? 294 - d.b[0] - d.b[2] : d.b[0]) : 0; y: d ? d.b[1] : 0; width: d ? d.b[2] : 0; height: d ? d.b[3] : 0
}
