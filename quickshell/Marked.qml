import QtQuick

// Behind the selected row of a list.
Rectangle {
    radius: Theme.radiusSmall
    color: Theme.pixel ? "#ffe58a" : Theme.cardHover
    border { width: Theme.pixel ? 2 : 0; color: Theme.text }
    gradient: Theme.lantern ? light : null
    Gradient {
        id: light
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Theme.alpha(Theme.primary, 0.28) }
        GradientStop { position: 1; color: Theme.alpha(Theme.primary, 0) }
    }
}
