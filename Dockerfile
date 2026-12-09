# CoSTAR: Instructing collaborative robots with behavior trees and vision (Paxton et al., ICRA 2017)
# ROS Indigo / Ubuntu 14.04 catkin workspace following install_indigo.sh + .travis.yml,
# with the external repositories pinned to commits from 2016-2017, plus a headless demo.
#
# Build:   docker build --progress=plain -t osrr/cpaxton__costar_stack:demo .
#
# Run the headless demo (prints "[demo] RESULT: PASS|FAIL"):
#          docker run --rm --cpus=3 -e ROS_DOMAIN_ID=431 osrr/cpaxton__costar_stack:demo
#   1. perception: sp_segmenter (hierarchical semantic parsing, SHOT dictionary + linear SVM)
#      + ObjRecRANSAC pose estimation on the bundled sample point clouds of the "link"/"node"
#      structure-assembly blocks (CPU, no visualizer): docker/perception/sp_segmenter_demo.cpp;
#   2. simulation (docker/sim_test.py): Gazebo (gzserver only) with the KUKA LBR iiwa14 + the
#      CoSTAR bringup (iiwa14_s_model.launch sim:=true without the Qt Instructor/RViz: MoveIt,
#      predicator, librarian, waypoint manager, gripper server, iiwa CostarArm driver);
#      a) the upstream costar_bringup/tests/iiwa_test.py steps (reported; ServoToPose from the
#         q=0 start fails at this commit, see the log), b) ServoToHome then the same ServoToPose,
#         end-effector TF checked to 2 decimals, c) a Behavior Tree made of beetree nodes and the
#         Instructor's own plugin nodes (MOVE TO HOME, MOVE TO [waypoint], with a selector
#         fallback over a missing waypoint) ticked at 10 Hz without the GUI.
#   Single steps:  docker run --rm --cpus=3 osrr/cpaxton__costar_stack:demo /docker/run_demo.bash perception|sim
#
# ROS 1 master port = 11300 + ROS_DOMAIN_ID (11731 for 431) so parallel runs do not clash.
# The Instructor GUI (Qt) and real hardware drivers (UR5/iiwa/Robotiq/camera) are built but not run.

FROM ros:indigo-perception

SHELL ["/bin/bash", "-c"]
ENV DEBIAN_FRONTEND=noninteractive

# ROS packages first (install_indigo.sh / .travis.yml order: ROS basics, then the PPAs)
RUN apt-get update && apt-get install -y --no-install-recommends \
        python-catkin-tools python-wstool git wget ca-certificates software-properties-common \
        libvtk5-dev libboost-all-dev libeigen3-dev graphviz python-wxgtk2.8 python-sklearn \
        python-pygraphviz python-networkx python-qt4 mongodb xvfb \
        ros-indigo-moveit \
        ros-indigo-moveit-ros-move-group ros-indigo-moveit-planners-ompl \
        ros-indigo-moveit-fake-controller-manager ros-indigo-moveit-simple-controller-manager \
        ros-indigo-moveit-ros-visualization ros-indigo-moveit-setup-assistant ros-indigo-moveit-commander \
        ros-indigo-gazebo-ros-pkgs ros-indigo-gazebo-ros-control ros-indigo-ros-control ros-indigo-ros-controllers \
        ros-indigo-joint-state-controller ros-indigo-joint-trajectory-controller \
        ros-indigo-position-controllers ros-indigo-velocity-controllers ros-indigo-effort-controllers \
        ros-indigo-control-toolbox ros-indigo-realtime-tools \
        ros-indigo-ar-track-alvar ros-indigo-ar-track-alvar-msgs \
        ros-indigo-robot-state-publisher ros-indigo-joint-state-publisher ros-indigo-xacro \
        ros-indigo-tf-conversions ros-indigo-eigen-conversions ros-indigo-kdl-parser ros-indigo-urdfdom-py \
        ros-indigo-rqt-gui ros-indigo-rqt-gui-py ros-indigo-xdot ros-indigo-soem ros-indigo-socketcan-interface \
        ros-indigo-openni2-launch ros-indigo-rgbd-launch ros-indigo-warehouse-ros ros-indigo-ur-msgs \
    && rm -rf /var/lib/apt/lists/*

# install_indigo.sh: PCL 1.7.2 and OpenCV-nonfree PPAs (both still served by Launchpad for trusty).
# libopencv-nonfree needs the PPA's exact OpenCV 2.4.8 build, which sorts older than trusty-updates'
# 2.4.8 (ubuntu1.2): pin the OpenCV packages to the PPA and name every installed OpenCV package
# so apt downgrades them together (same upstream 2.4.8 ABI; apt's resolver gives up otherwise).
RUN add-apt-repository --yes ppa:v-launchpad-jochen-sprickerhof-de/pcl \
    && add-apt-repository --yes ppa:xqms/opencv-nonfree \
    && printf 'Package: libopencv* libcv* libcvaux* libhighgui* opencv-data python-opencv\nPin: release o=LP-PPA-xqms-opencv-nonfree\nPin-Priority: 1001\n' > /etc/apt/preferences.d/opencv-nonfree \
    && apt-get update \
    && apt-get install -y --force-yes --no-install-recommends libpcl-all libopencv-nonfree-dev libopencv-nonfree2.4 \
         $(dpkg -l | awk '/^ii +(libopencv|opencv-data|python-opencv)/{print $2}' | sed 's/:amd64//') \
    && rm -rf /var/lib/apt/lists/*

# Sister repositories (install_indigo.sh / .travis.yml), pinned to 2016-2017 commits
WORKDIR /root/costar_ws/src
RUN set -e; clone() { git clone -q "$1" "$2" && git -C "$2" checkout -q "$3" && echo "$2 @ $(git -C $2 log -1 --format='%h %ad' --date=short)"; }; \
    clone https://github.com/cpaxton/iiwa_stack.git          iiwa_stack       aabb549 ; \
    clone https://github.com/ros-industrial/robotiq.git      robotiq          22f8b00 ; \
    clone https://github.com/jhu-lcsr/ObjRecRANSAC.git       ObjRecRANSAC     8c65cc8 ; \
    clone https://github.com/jbohren/rqt_dot.git             rqt_dot          c04b692 ; \
    clone https://github.com/gt-ros-pkg/hrl-kdl.git          hrl-kdl          d2f3bd1 ; \
    clone https://github.com/xqms/ur_modern_driver.git       ur_modern_driver 94b1ebf ; \
    clone https://github.com/cpaxton/dmp.git                 dmp              7f91653 ; \
    rm -rf */.git ; \
    sed -i 's/^cmake_policy(SET CMP0053 OLD)/if(POLICY CMP0053)\n  cmake_policy(SET CMP0053 OLD)\nendif()/' \
        $(grep -rl CMP0053 ObjRecRANSAC --include=CMakeLists.txt)
# dmp: 343e331 (2015, last before 2018) asks catkin for an 'eigen' component that Indigo does not
#      provide; 7f91653 "CMake fixes" (2018-05-09, = 2018_05_09.rosinstall era) is used instead.
# ObjRecRANSAC sets policy CMP0053 (CMake >= 3.1) but trusty has CMake 2.8.12: guard it.

# upstream sources only (docker/ is copied later so editing it does not invalidate the catkin build)
COPY costar_bringup    /root/costar_ws/src/costar_stack/costar_bringup
COPY costar_component  /root/costar_ws/src/costar_stack/costar_component
COPY costar_gripper    /root/costar_ws/src/costar_stack/costar_gripper
COPY costar_instructor /root/costar_ws/src/costar_stack/costar_instructor
COPY costar_librarian  /root/costar_ws/src/costar_stack/costar_librarian
COPY costar_perception /root/costar_ws/src/costar_stack/costar_perception
COPY costar_predicator /root/costar_ws/src/costar_stack/costar_predicator
COPY costar_robot      /root/costar_ws/src/costar_stack/costar_robot
COPY costar_tools      /root/costar_ws/src/costar_stack/costar_tools
COPY external          /root/costar_ws/src/costar_stack/external

# Packages that need hardware SDKs not relevant for the demo
RUN touch iiwa_stack/iiwa_hw/CATKIN_IGNORE

WORKDIR /root/costar_ws
RUN source /opt/ros/indigo/setup.bash && catkin init \
    && catkin config --extend /opt/ros/indigo --cmake-args -DCMAKE_BUILD_TYPE=Release \
    && catkin build -j3 -p1 --no-status --continue-on-failure 2>&1 | tee /root/catkin_build.log | grep -E "^(Starting|Finished|Failed|Abandoned|\[build\])|Errors" ; \
    grep -E "\[build\] (Summary|Failed|Abandoned)" /root/catkin_build.log || true

# python-gobject/gtk2: imported by xdot via beetree/instructor (undeclared dependency)
RUN apt-get update && apt-get install -y --no-install-recommends python-gobject python-gtk2 \
    && rm -rf /var/lib/apt/lists/*

COPY docker /docker
RUN chmod +x /docker/*.bash /docker/*.py 2>/dev/null; \
    mkdir -p /root/costar_ws/devel/lib/costar_robot_manager \
    && cp /docker/iiwa_driver_osrr.py /root/costar_ws/devel/lib/costar_robot_manager/ \
    && source /root/costar_ws/devel/setup.bash && mkdir -p /docker/build && cd /docker/build \
    && cmake /docker/perception -DCMAKE_BUILD_TYPE=Release > /dev/null && make -j3

ENV ROS_DOMAIN_ID=431
CMD ["/docker/run_demo.bash"]
