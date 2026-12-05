import QtQuick
import qs.components
import qs.config

// Select over the Theme.fontSize tokens. Bind `value` to a setting and write
// it back in onPicked.
Select {
    id: root

    property string value
    signal picked(string value)

    readonly property var options: Object.keys(Theme.fontSize)
    readonly property var labels: ({ sm: "Small", base: "Medium", lg: "Large" })

    model: options
    currentIndex: Math.max(0, options.indexOf(value))
    labelOf: name => `${labels[name] ?? name} (${Theme.fontSize[name]}pt)`
    onActivated: index => picked(options[index])
}
