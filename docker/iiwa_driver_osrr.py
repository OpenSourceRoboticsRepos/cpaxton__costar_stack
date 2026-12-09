#!/usr/bin/env python
# Copy of costar_robot/costar_robot_manager/scripts/iiwa_driver.py (installed into
# devel/lib/costar_robot_manager by the Dockerfile). The upstream script still calls
# CostarIIWADriver(table_frame="/world"), but the table_frame keyword was removed from
# CostarArm.__init__ in commit 3ad6848 (2018-03-13, "joint space moves"), so the iiwa driver
# dies at startup with "TypeError: __init__() got an unexpected keyword argument 'table_frame'".
# The table frame now comes from the ~/costar/robot/table_frame parameter.
import rospy
from costar_robot import CostarIIWADriver

rospy.init_node('costar_iiwa_driver')
driver = CostarIIWADriver()

rate = rospy.Rate(60)

while not rospy.is_shutdown():
  driver.tick()
  rate.sleep()
