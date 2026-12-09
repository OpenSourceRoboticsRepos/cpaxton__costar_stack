# Headless copy of sp_segmenter's src/main_sample_semantic_segmentation.cpp, linked against the
# libraries built by catkin in /root/costar_ws (no PCL viewer, no CUDA).
cmake_minimum_required(VERSION 2.8.3)
project(costar_perception_demo)
find_package(PCL REQUIRED)
find_package(OpenCV 2 REQUIRED)
find_package(Boost REQUIRED COMPONENTS system filesystem)
find_package(OpenMP)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -std=c++11 -O3 ${OpenMP_CXX_FLAGS}")
set(SPS /root/costar_ws/src/costar_stack/costar_perception/sp_segmenter)
set(WS  /root/costar_ws)
add_definitions(${PCL_DEFINITIONS} -DUSE_OBJRECRANSAC)
include_directories(${SPS}/include ${SPS}/utility ${WS}/src/ObjRecRANSAC/src ${WS}/devel/include
                    ${PCL_INCLUDE_DIRS} ${OpenCV_INCLUDE_DIRS} ${Boost_INCLUDE_DIRS} /usr/include/vtk-5.8)
file(GLOB_RECURSE SPS_LIBS ${WS}/devel/lib/libSemanticSegmentation.* ${WS}/build/sp_segmenter/libSemanticSegmentation.*)
message(STATUS "SemanticSegmentation: ${SPS_LIBS}")
foreach(L SemanticSegmentation GreedyObjRecRANSAC DataParser PoolLib Utility linear ObjRecRANSAC)
  find_library(LIB_${L} ${L} PATHS ${WS}/devel/lib ${WS}/build/sp_segmenter ${WS}/build/objrecransac
               ${WS}/devel/.private/sp_segmenter/lib ${WS}/devel/.private/objrecransac/lib NO_DEFAULT_PATH)
  message(STATUS "${L}: ${LIB_${L}}")
  list(APPEND DEMO_LIBS ${LIB_${L}})
endforeach()
add_executable(sp_segmenter_demo sp_segmenter_demo.cpp)
target_link_libraries(sp_segmenter_demo ${DEMO_LIBS} ${PCL_LIBRARIES} ${OpenCV_LIBRARIES} ${Boost_LIBRARIES}
                      vtkCommon vtkFiltering vtkGraphics vtkIO)
