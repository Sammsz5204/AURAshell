import qs.core
import QtQuick

SpringAnimation {
    property var profile: Motion.spatialFast
    spring: profile.spring
    damping: profile.damping
    epsilon: 0.08
}
