---
venue: ICRA
year: 2017
repo: cpaxton__costar_stack
url: https://github.com/cpaxton/costar_stack
commit: 032bc4e
paper: "CoSTAR: Instructing collaborative robots with behavior trees and vision"
languages: Python 2.7, C++ (ROS catkin workspace)
ros: ROS 1 Indigo
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.bash, docker/sim_test.py, docker/iiwa_driver_osrr.py, docker/launch/iiwa_gazebo_headless.launch, docker/launch/iiwa14_s_model_sim_headless.launch, docker/perception/CMakeLists.txt, docker/perception/sp_segmenter_demo.cpp
base_image: ros:indigo-perception
gpu_required: "no"
data: "bundled (sp_segmenter sample Kinect-style point clouds, SHOT dictionary, link/node SVMs and meshes)"
demo: "sp_segmenter + ObjRecRANSAC on the bundled sample scene (link/node blocks); Gazebo iiwa14 (gzserver) + CoSTAR bringup: upstream iiwa_test.py steps, ServoToHome + ServoToPose, and a Behavior Tree of beetree + Instructor plugin nodes (home, selector fallback over a missing waypoint, two waypoints) ticked headless"
run_command: docker build --progress=plain -t osrr/cpaxton__costar_stack:demo . && docker run --rm --cpus=3 -e ROS_DOMAIN_ID=431 osrr/cpaxton__costar_stack:demo
result: partial
result_detail: "All 76 catkin packages build (Indigo, PCL 1.7.2 and OpenCV-nonfree PPAs). Perception: 6083 foreground points (authors' reference cloud 6071), 5 objects (3 links, 2 nodes) posed by ObjRecRANSAC in 1.5 s on CPU. Sim: the upstream iiwa_test.py ServoToPose fails at HEAD (no IK from q=0); after ServoToHome the same pose is reached (error < 1 mm); the BT (home, failing waypoint, fallback to wp_a, wp_b) ends SUCCESS in 127 ticks with both waypoints reached. The paper's real-robot results (UR5 assembly, 10/10 trials) cannot be reproduced."
fixes: "OpenCV packages pinned to the xqms/opencv-nonfree PPA build and downgraded together (--force-yes), otherwise libopencv-nonfree-dev is uninstallable; ROS packages installed before the PPAs; ObjRecRANSAC cmake_policy(CMP0053) guarded (needs CMake >= 3.1, trusty has 2.8.12); dmp pinned to the 2018 'CMake fixes' commit (2015 commit asks for a missing catkin 'eigen' component); ros-indigo-ur-msgs added for ur_modern_driver; python-gobject/python-gtk2 added (xdot import via beetree); iiwa driver script copied without the removed table_frame kwarg; static world->table_center TF for the simulation; gzserver-only Gazebo launch and bringup without Instructor/RViz; headless copy of the sp_segmenter sample (no PCL viewer, no CUDA)"
image_size: 3.14 GB
build_minutes: 15
work_minutes: 120
date: "2026-12-09"
---

## Summary

CoSTAR is JHU's end-user system for authoring robot tasks as Behavior Trees, with perception
(sp_segmenter + ObjRecRANSAC) and motion (CostarArm on MoveIt and KDL) components. The authors ran it
on a KUKA LBR iiwa and a UR5 with Robotiq grippers and an RGB-D camera, and the Instructor is a
PyQt4 GUI. The paper's quantitative result is that the UR5 structure-assembly task worked in 10 of
10 real trials. The rest of the paper is qualitative: tasks built at Hannover Messe and the KUKA
Innovation Award.

The full ROS Indigo workspace now builds in Docker. That is 76 packages: the stack plus iiwa_stack,
robotiq, ObjRecRANSAC, rqt_dot, hrl-kdl, ur_modern_driver and dmp. It needed several fixes for rot
and undeclared dependencies. Two headless demos run:

- **Perception.** The authors' sample semantic-segmentation program runs on the bundled point
  clouds. It finds 3 "link" and 2 "node" assembly blocks with 6-DoF poses.
- **Simulation.** Gazebo runs with the iiwa14 and the CoSTAR bringup. The upstream test as written
  fails at HEAD. After a ServoToHome the arm reaches the test pose. A Behavior Tree built from the
  beetree library and the Instructor's own plugin nodes then executes headless and reaches its
  waypoints.

The result is `partial`: real-robot experiments and the GUI user workflow are out of reach.

## Repository

- HEAD 032bc4e (2018-09-10), master. That is about 1.5 years after the paper; there are no tags or
  releases.
- 53 catkin packages in the stack, plus `external/beetree` and `external/xdot`.
  `sequential_scene_parsing` is CATKIN_IGNOREd upstream because it needs Bullet.
- There are three install routes, and they disagree:
  - `install_indigo.sh` and `.travis.yml` clone cpaxton/iiwa_stack, jhu-lcsr/ObjRecRANSAC and
    ur_modern_driver (thread_safety branch), then run rosdep.
  - `docs/install.md` clones SalvoVirga/iiwa_stack and the sniekum ar_track_alvar repos, runs
    rosdep, and only then clones ObjRecRANSAC in a later step.
  - `costar.rosinstall` and the dated rosinstall files use git@ SSH URLs (they need a GitHub key),
    and the 2015/2018 files list private git.lcsr.jhu.edu repos.
- The README test (`rosrun costar_bringup iiwa_test.py`) starts Gazebo with its GUI. Travis CI has
  the test commented out, and the travis-ci.org badge is dead.
- Bundled data: `costar_perception/sp_segmenter/data` (UW SHOT dictionary, link/node SVMs, meshes)
  and `sample_pcd_data` (640x480 clouds of a table and of a scene with blocks, plus a segmented
  reference cloud).

## Steps

1. Read the README, install scripts, docs, the bringup launch files and `iiwa_test.py`. The
   paper's PDF (arXiv 1611.06145) reports one number: UR5 structure assembly, 10/10 successful
   trials, no perception failures, one pose inaccuracy compensated by the gripper.
2. Picked the base image `ros:indigo-perception`, already present locally, whose apt points to
   snapshots.ros.org/indigo/final. Pinned the sister repos to 2016-2017 commits:
   - iiwa_stack (cpaxton) aabb549, 2017-11
   - robotiq indigo-devel 22f8b00, 2016-11
   - ObjRecRANSAC 8c65cc8, 2017-08
   - rqt_dot c04b692
   - hrl-kdl d2f3bd1, 2017-06
   - ur_modern_driver thread_safety 94b1ebf, 2016-06

   ar_track_alvar comes from apt.
3. **OpenCV-nonfree PPA.** Both Launchpad PPAs (PCL 1.7.2 and xqms/opencv-nonfree) are still
   served for trusty. However, `libopencv-nonfree-dev` depends on the PPA's exact
   `2.4.8+dfsg1-2ubuntu1xqms1~trusty1` build, and that version sorts below trusty-updates'
   `2.4.8+dfsg1-2ubuntu1.2`:
   `libopencv-nonfree-dev : Depends: libopencv-features2d-dev (= ...xqms1~trusty1) but 2.4.8+dfsg1-2ubuntu1.2 is to be installed`.
   - A global pin to the PPA broke the MoveIt and RViz resolution.
   - The fix: install the ROS packages first (the order of install_indigo.sh), then pin only the
     OpenCV package names to the PPA, list every installed OpenCV package explicitly, and allow
     the downgrade with `--force-yes`. Upstream is the same 2.4.8, so the ABI does not change.
4. **First `catkin build`.** 62 of 75 packages built and 5 failed:
   - `dmp` (2015 commit): `Could not find ... "eigen"`, from `find_package(catkin COMPONENTS eigen)`.
     The authors fixed this in cpaxton/dmp 7f91653 "CMake fixes" (2018-05-09, the era of
     `2018_05_09.rosinstall`), so that commit is used.
   - `objrecransac`: `Policy "CMP0053" is not known to this version of CMake`. The 2017 ObjRecRANSAC
     needs CMake >= 3.1 but trusty ships 2.8.12. The policy line is wrapped in `if(POLICY CMP0053)`
     with a sed in the image. Because of this, sp_segmenter was abandoned.
   - `robotiq_c/s_model_control`: they need `robotiq_ethercat`, which I had ignored. It is built
     now, with ros-indigo-soem.
   - `ur_modern_driver`: needs `ur_msgs`, so `ros-indigo-ur-msgs` was added.

   After these fixes, **all 76 packages build** in 5 min with 3 jobs.
5. **Perception demo.** The upstream `sample_semantic_segmenter` opens a PCL viewer and blocks in
   `spin()`, and it asks for CUDA. `docker/perception/sp_segmenter_demo.cpp` is a copy with the same
   parameters and data, but with the visualizer and CUDA off, and with timings and label counts
   added. It links against the catkin-built libraries. The first compile failed with
   `'round' is not a member of 'std'`, fixed by adding `-std=c++11`.
6. **Simulation.** I wrote a gzserver-only version of `iiwa_gazebo.launch`, because the upstream
   file does not pass `gui` to `iiwa_world.launch`. I also wrote a copy of `iiwa14_s_model.launch
   sim:=true` with `start_instructor:=false rviz:=false`. First run: `/costar/ServoToPose` never
   appeared, because the iiwa driver died:
   `TypeError: __init__() got an unexpected keyword argument 'table_frame'` (scripts/iiwa_driver.py).
   - The keyword was removed from `CostarArm.__init__` in 3ad6848 (2018-03-13, "joint space moves"),
     but the iiwa script was never updated. The iiwa path has been broken at HEAD since March 2018.
     `docker/iiwa_driver_osrr.py` is the same script without the keyword.
   - Next: `tf2.TransformException: canTransform: source_frame table_center does not exist`.
     `CostarArm.handle_tick()` now requires the table frame, which on the real cell came from an AR
     marker. The sim launch publishes a static `world -> table_center` at 0.6 m.
   - Gazebo also logs `Unable to download model[model://ground_plane]` (and `sun`): the
     gazebosim.org/models database is gone. This is harmless because the robot is fixed to the
     world.
7. **Upstream test logic.** With the driver up, the 3 `ServoToPose` calls of `iiwa_test.py` return
   `FAILURE -- no trajectory points` with "No IK solution on cartesian move target". The arm starts
   at q = 0 (straight up, a singularity) and KDL IK finds no solution from there. Also, the test's
   home check is vacuous: `js_cb` assigns a local `q`.

   Following the Instructor workflow, a `ServoToHome` (joint move to the configured home) is done
   first. The same `ServoToPose` then succeeds.
8. **Behavior Tree.** It is built from `beetree` (`NodeRoot`, `NodeSequence`, `NodeSelector`) and
   the Instructor plugin node classes `instructor_plugins.home.NodeHome` and
   `instructor_action_waypoint.NodeActionWaypoint`. These are the classes the GUI instantiates. The
   tree is ticked at 10 Hz like the Instructor's timer. Importing the plugins failed with
   `ImportError: No module named gobject` (xdot): `python-gobject` and `python-gtk2` are undeclared
   dependencies, now installed.
9. Ran the full default demo with `--cpus=3`. Total time 1 min 44 s.

## Result

```
[perception] table cloud: 307200 points, table segmentation 0.0393529 s
[perception] scene cloud: 307200 points
[perception] semantic segmentation: 6083 labelled points in 0.982298 s; label 1: 5002 label 2: 1081
[perception] reference foreground cloud bundled by the authors (segmented_sample_point_cloud.pcd): 6071 points vs 6083 here
[perception] ObjRecRANSAC pose estimation: 5 objects in 1.52363 s
[perception]   obj_link_uniform_1 model=link_uniform conf=0.455 xyz=(0.255536, -0.0101808, 0.837374) ...
[perception]   obj_link_uniform_2 model=link_uniform conf=0.326 xyz=(-0.0258022, 0.0205212, 1.01996) ...
[perception]   obj_link_uniform_3 model=link_uniform conf=0.3974 xyz=(0.0863485, -0.157857, 0.99962) ...
[perception]   obj_node_uniform_1 model=node_uniform conf=0.1608 xyz=(0.249149, 0.0908902, 0.918673) ...
[perception]   obj_node_uniform_2 model=node_uniform conf=0.3132 xyz=(-0.136199, 0.0859141, 0.940042) ...
[demo] perception: PASS
[sim] CoSTAR bringup up after 4.2 s (/costar/ServoToPose available)
[sim] TEST 1: HOME  joint positions = ['-0.000', '0.000', '-0.000', '-0.000', '-0.000', '0.000', '-0.000']
[sim] ServoToPose call 1 ack: FAILURE -- no trajectory points
[sim] TEST 2: ServoToPose  endpoint = (0.0000, -0.0000, 1.3060) ... goal = (0.4402, 0.0209, 0.4063)  error = 1001.8 mm  -> FAIL
[sim] ServoToHome ack: SUCCESS -- moved to pose
[sim] joint positions at home = ['-0.140', '0.270', '0.200', '-1.930', '-0.000', '0.880', '1.410']
[sim] ServoToPose (from home) ack: SUCCESS -- moved to pose
[sim] TEST 2b: home, then ServoToPose  endpoint = (0.4402, 0.0209, 0.4063) rot = ['0.471', '0.547', '-0.414', '0.555']  error = 0.0 mm  -> PASS
[sim] tick 1 (0.0 s): root status RUNNING
[sim] MOVE TO [wp_a] succeeded: endpoint = (0.4500, -0.1500, 0.4500), wp_a error = 0.00 mm
[sim] tick 127 (12.7 s): root status SUCCESS
[sim] BT finished with SUCCESS after 127 ticks / 15.8 s; endpoint = (0.4000, 0.2000, 0.3500), wp_b error = 0.00 mm -> PASS
[sim] SUMMARY behavior_tree=PASS joint_states=PASS servo_to_pose_from_home=PASS upstream_iiwa_test=FAIL
[demo] perception=PASS sim=PASS
[demo] RESULT: PASS
```

In the BT log, `MOVE TO [wp_missing]` fails with `"wp_missing" passed to lookupTransform ... does
not exist`. The selector then ticks `MOVE TO [wp_a]`. This is the preemption/fallback pattern the
paper describes for the polishing task.

- **Perception.** The foreground segmentation matches the authors' bundled reference cloud to 0.2%
  (6083 vs 6071 points). Two runs gave the same 5 objects with positions within about 2.5 mm.
  ObjRecRANSAC is randomized, so confidences vary (for example 0.16 to 0.30 for one node).
- **Paper comparison.** The paper reports perception qualitatively. Its "no perception failures in
  10 trials" figure concerns live data on the UR5 and cannot be checked offline.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/cpaxton__costar_stack.git
cd cpaxton__costar_stack
docker build --progress=plain -t osrr/cpaxton__costar_stack:demo .
docker run --rm --cpus=3 -e ROS_DOMAIN_ID=431 osrr/cpaxton__costar_stack:demo
# single parts:
docker run --rm --cpus=3 osrr/cpaxton__costar_stack:demo /docker/run_demo.bash perception
docker run --rm --cpus=3 -e ROS_DOMAIN_ID=431 osrr/cpaxton__costar_stack:demo /docker/run_demo.bash sim
```

The build needs network access to snapshots.ros.org, archive.ubuntu.com, the two Launchpad PPAs and
GitHub (about 15 min; image 3.14 GB). No GPU is needed.

## Limitations / notes

- **Not reproduced:** the paper's experiments. Those are real UR5/iiwa tasks with a structured-light
  camera, Robotiq grippers and end users building trees in the Qt Instructor (10/10 assembly
  trials). The GUI itself is built but not run headless.
- **Upstream test.** `iiwa_test.py` as written fails at HEAD, for two reasons: the iiwa driver script
  crashes (the `table_frame` kwarg), and even with that fixed, IK from the q = 0 start finds no
  solution. The demo reports this sub-test as FAIL and requires only the home-first variant and the
  BT.
- **Simulation fidelity.** Gazebo's PositionJointInterface sets joint positions directly, so the
  "0.0 mm" errors measure the CostarArm IK/trajectory and the TF chain, not dynamics.
- **Simulation table frame.** The `table_center` frame is a simulation stand-in. SmartMove and
  predicator queries over detected objects are not exercised in simulation: no camera, and the
  `det_obj_republisher` dies for lack of `/costar/smartmove/sp_segmenter_namespace`.
- **ObjRecRANSAC CPU path.** The upstream sample enables CUDA; the GPU build was not tried.
- **Commit pinning.** External repos are pinned to 2016-2017 commits, except dmp (2018-05). The
  costar_stack commit itself is the 2018-09 HEAD as checked out, not the March 2017 paper version.

## Comparison with Try to Start It! (2018)

Cervera's RA-L 2019 review cites this repository as ref. [26] ("costar-stack"). It recorded:

- **Table I.** Ubuntu 14.04, ROS Indigo, C++ and Python, with dependencies "Git, Catkin Build Tools,
  OpenCV 2.4 nonfree". It is one of the few entries with a complete OS and ROS specification.
- **Fig. 5.** It failed in the **Build** phase.
- **Table III.** The error was `Cannot locate rosdep definition for [objrecransac]`, with fix "No".
  The text attributes it, like team_acrv_2016, to "a wrong order of the installation instructions".
- It is not listed in Table IV (working images) or Table V (ongoing work).

**Still the same**

- `docs/install.md` (last changed 2017-06) still runs `rosdep install --from-paths ./ --ignore-src`
  in Step 2 and only clones ObjRecRANSAC later, in a separate block. Followed literally, sp_segmenter's
  `objrecransac` dependency is unresolvable at rosdep time, which is the 2018 error.
  `install_indigo.sh` and `.travis.yml` do clone ObjRecRANSAC first. The repo carries three
  inconsistent install procedures: different iiwa_stack and ar_track_alvar forks, and SSH-only
  rosinstall files.
- Platform information is still accurate: Ubuntu 14.04, Indigo, and OpenCV 2.4 nonfree from the
  xqms PPA, which still exists.
- There is still no run example that works without hardware beyond the iiwa Gazebo test, and that
  test is not run in CI (commented out in `.travis.yml`).

**Changed / new problems**

- With the clone order fixed, the build no longer fails on rosdep. It hits these issues, none of
  them documented:
  - the OpenCV-nonfree PPA build is incompatible with the current trusty-updates OpenCV, so a pinned
    downgrade is needed;
  - the 2017 ObjRecRANSAC needs CMake >= 3.1, but trusty ships 2.8.12;
  - the 2015 `dmp` commit does not configure on Indigo (fixed upstream only in 2018);
  - `ur_msgs` and `python-gobject` are missing dependencies.

  Once these are handled, all 76 packages build.
- Code rot inside the repository after the review: since 2018-03 the iiwa driver script crashes
  (removed `table_frame` keyword). The arm now also needs a `table_center` TF. As a result, the
  README's own "if this test passes, CoSTAR is set up right" test cannot pass at HEAD.
- External services are gone: travis-ci.org (status badge) and the gazebosim.org model database
  (`ground_plane` and `sun` models). All GitHub sister repositories are still reachable.

**Not available then or now**

- The robots, the camera and the Hannover/KUKA demo tools. `docs/startup.md` notes that some tools
  are withheld under an IP agreement with Ready Robotics.
- The private `git.lcsr.jhu.edu` repositories listed in the 2015/2018 rosinstall files.
- Any quantitative benchmark beyond the 10/10 real-robot assembly trials. The bundled sp_segmenter
  sample and the iiwa simulation are the only offline entry points, and they now run in Docker.
