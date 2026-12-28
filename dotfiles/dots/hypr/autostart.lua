o.launch_on_start("hyprsunset")
o.exec_on_start('qs --no-duplicate --path "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/idle-suspend.qml"')
