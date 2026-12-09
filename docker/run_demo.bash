#!/bin/bash
# Headless CoSTAR demo. Usage: run_demo.bash [all|perception|sim]   (default: all)
#   perception : sp_segmenter + ObjRecRANSAC on the bundled sample point clouds
#   sim        : Gazebo iiwa14 + CoSTAR bringup; upstream iiwa_test.py checks, then a CoSTAR
#                Behavior Tree (beetree + Instructor plugin nodes) ticked headless
# Prints "[demo] RESULT: PASS|FAIL".
set -u
MODE=${1:-all}
set +u; source /root/costar_ws/devel/setup.bash; set -u
DOMAIN=${ROS_DOMAIN_ID:-431}
export ROS_MASTER_URI=http://localhost:$((11300 + DOMAIN))
export GAZEBO_MASTER_URI=http://localhost:$((11400 + DOMAIN))
export ROS_HOME=/tmp/roshome; mkdir -p $ROS_HOME
PASS_P=skip; PASS_S=skip

if [[ $MODE == all || $MODE == perception ]]; then
  echo "[demo] === 1. perception: sp_segmenter + ObjRecRANSAC on bundled sample clouds ==="
  cd /root/costar_ws/src/costar_stack/costar_perception/sp_segmenter
  if timeout 900 /docker/build/sp_segmenter_demo 2>/tmp/perception.err | tee /tmp/perception.out; then
    PASS_P=PASS; else PASS_P=FAIL; tail -20 /tmp/perception.err; fi
  echo "[demo] perception: $PASS_P"
fi

if [[ $MODE == all || $MODE == sim ]]; then
  echo "[demo] === 2. iiwa14 Gazebo simulation + CoSTAR bringup + Behavior Tree ==="
  roscore -p $((11300 + DOMAIN)) > /tmp/roscore.log 2>&1 &
  RC=$!
  sleep 4
  timeout 900 python /docker/sim_test.py; rc=$?
  [[ $rc == 0 ]] && PASS_S=PASS || PASS_S=FAIL
  echo "[demo] sim: $PASS_S"
  rosnode kill -a > /dev/null 2>&1
  pkill -f roslaunch; pkill -f gzserver; sleep 3
  kill $RC 2>/dev/null; wait 2>/dev/null
fi

echo "[demo] perception=$PASS_P sim=$PASS_S"
if [[ $PASS_P != FAIL && $PASS_S != FAIL ]]; then echo "[demo] RESULT: PASS"; exit 0
else echo "[demo] RESULT: FAIL"; exit 1; fi
