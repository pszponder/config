import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland

ShellRoot {
    id: root

    // Track both thresholds so switching power sources preserves elapsed idle time.
    readonly property bool suspendDue: acIdle.isIdle || (UPower.onBattery && batteryIdle.isIdle)
    property bool attempted: false

    onSuspendDueChanged: {
        if (suspendDue && !attempted && !suspendProcess.running) {
            attempted = true
            suspendProcess.running = true
        }
    }

    IdleMonitor {
        id: batteryIdle
        timeout: 600
        respectInhibitors: true
        onIsIdleChanged: if (!isIdle) root.attempted = false
    }

    IdleMonitor {
        id: acIdle
        timeout: 900
        respectInhibitors: true
    }

    Process {
        id: suspendProcess
        command: ["sh", "-c", '
            if [ ! -e "$HOME/.local/state/omarchy/indicators/stay-awake" ]; then
                exec systemctl --check-inhibitors=yes suspend
            fi
        ']
    }
}
