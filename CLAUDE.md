# CLAUDE.md

## What this is

CoSTAR (Collaborative System for Task Automation and Recognition), JHU LCSR: an end-user system
for authoring robot task plans as Behavior Trees, with integrated perception and planning
(Paxton, Hundt, Jonathan, Guerin, Hager, "CoSTAR: Instructing Collaborative Robots with Behavior
Trees and Vision", ICRA 2017, arXiv:1611.06145). The original system ran on a KUKA LBR iiwa and
a UR5 with Robotiq grippers and a structured-light RGB-D camera. ROS Indigo / Ubuntu 14.04,
catkin workspace, Python 2.7 + C++.

## Layout (catkin packages)

- `costar_instructor/` - Qt (PyQt4) Instructor UI. `instructor_core` holds the GUI and the
  generic BT node GUIs; `instructor_plugins` holds the leaf operations (`home.py` MOVE TO HOME,
  `instructor_action_waypoint.py` MOVE TO [waypoint], gripper, detect objects, SmartMove...).
  Each plugin is a `*GUI` widget plus a `beetree` node class (mostly `ServiceNode`: runs a ROS
  service call in a thread, returns RUNNING/SUCCESS/FAILURE when ticked).
- `external/beetree/` - the Behavior Tree library (`beetree_core.py`: Sequence, Selector,
  Iterator, Parallel*, Repeat/Reset/IgnoreFail/WaitForSuccess decorators, Root, graphviz dot).
- `costar_robot/costar_robot_manager` - `CostarArm` component (`costar_arm.py`) with services
  `/costar/ServoToPose`, `ServoToJoints`, `PlanToPose`, `ServoToHome`, `SetServoMode`, ...;
  `iiwa_driver.py`, `ur_driver.py`, `psm_driver.py` subclass it. Uses hrl-kdl + MoveIt.
- `costar_predicator/` - Predicator: predicate (symbolic knowledge) modules (geometry, movement,
  occupancy, ...). `costar_librarian/` - file management for waypoints/trees.
- `costar_perception/sp_segmenter` - hierarchical semantic parsing (SHOT/FPFH/color features,
  dictionary + linear SVM) + ObjRecRANSAC pose estimation; bundled SVMs, meshes and sample PCDs.
  `sequential_scene_parsing` is CATKIN_IGNOREd upstream (needs Bullet).
- `costar_gripper/`, `costar_tools/`, `costar_bringup/` (launch files, `tests/iiwa_test.py`).

## Build (upstream)

`install_indigo.sh` / `.travis.yml`: ROS Indigo, PPAs for PCL 1.7.2 and OpenCV-nonfree, clone
iiwa_stack (cpaxton fork), robotiq, ObjRecRANSAC (jhu-lcsr), rqt_dot, ar_track_alvar, hrl-kdl,
ur_modern_driver (xqms, thread_safety), then `rosdep install` and `catkin build`.

## Run (upstream)

- Real robot: `roslaunch costar_bringup iiwa14_s_model.launch` (+ GRL driver, sp_segmenter).
- Simulation: `roslaunch iiwa_gazebo iiwa_gazebo.launch trajectory:=false` then
  `roslaunch costar_bringup iiwa14_s_model.launch sim:=true start_sim:=false`.
- Test: `rosrun costar_bringup iiwa_test.py` (Gazebo + move to a pose).

## Docker (replication)

- `Dockerfile` (root): `ros:indigo-perception` (snapshots.ros.org/indigo/final), apt packages,
  the two PPAs (OpenCV pinned to the nonfree PPA build), sister repos pinned to 2016-2017 commits,
  `catkin build -j3`, then builds `docker/perception` (headless sp_segmenter sample).
- `docker/run_demo.bash [all|perception|sim]` - default CMD, prints `[demo] RESULT: PASS|FAIL`.
- `docker/perception/` - headless copy of `sp_segmenter/src/main_sample_semantic_segmentation.cpp`.
- `docker/sim_test.py` - upstream `iiwa_test.py` logic headless + a BT built from beetree and the
  Instructor plugin nodes, ticked at 10 Hz.
- `docker/launch/` - gzserver-only iiwa Gazebo launch and the iiwa14 sim bringup without the
  Instructor/RViz GUI, plus a static `world -> table_center` TF (CostarArm needs a table frame).
- `docker/iiwa_driver_osrr.py` - upstream `scripts/iiwa_driver.py` without the `table_frame`
  keyword that CostarArm no longer accepts (the upstream script crashes at this commit).
- Known issues at HEAD: upstream `iiwa_test.py` ServoToPose from q=0 fails (no KDL IK from the
  singular start pose; works after ServoToHome); `docs/install.md` runs rosdep before cloning
  ObjRecRANSAC; ObjRecRANSAC needs CMake >= 3.1 (policy guarded in the image); dmp needs the
  2018 "CMake fixes" commit; python-gobject is an undeclared dependency.

```
docker build --progress=plain -t osrr/cpaxton__costar_stack:demo .
docker run --rm --cpus=3 -e ROS_DOMAIN_ID=431 osrr/cpaxton__costar_stack:demo
```
ROS master port is 11300 + ROS_DOMAIN_ID.
