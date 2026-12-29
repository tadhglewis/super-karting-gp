#!/bin/sh
# run.sh plan.json
cd /home/user/kwshot; XDG_DATA_HOME=/tmp/kw-$$ LP_NUM_THREADS=${T:-4} timeout ${LIM:-280} xvfb-run -a -s "-screen 0 3840x2160x24" /opt/g/godot --rendering-driver opengl3 --fixed-fps ${FPS:-60} --audio-driver Dummy -s test/ad.gd -- "$1" 2>&1 | grep -v -e "^$" -e leaked -e "at: ~" -e "in use at exit" -e "at: c" -e "Leaked instance" -e "Pages in use" -e godot-cpu | tail -${N:-60}
