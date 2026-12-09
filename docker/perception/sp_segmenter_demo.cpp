// Headless version of costar_perception/sp_segmenter/src/main_sample_semantic_segmentation.cpp
// (same parameters and bundled data; visualization and CUDA switched off, timings and
// per-label point counts printed). Run from the sp_segmenter directory (uses ./data, ./sample_pcd_data).
#include <iostream>
#include <map>
#include <boost/filesystem.hpp>
#include <boost/date_time/posix_time/posix_time.hpp>

#include "sp_segmenter/semantic_segmentation.h"

static double now_s() {
    return (boost::posix_time::microsec_clock::local_time() -
            boost::posix_time::ptime(boost::gregorian::date(1970,1,1))).total_microseconds() * 1e-6;
}

int main(int argc, char** argv)
{
    SemanticSegmentation segmenter;
    std::cerr << "Setting up the segmenter parameters.\n";
    segmenter.setDirectorySHOT("./data/UW_shot_dict");
    segmenter.setUseMultiClassSVM(true);
    segmenter.setUseBinarySVM(false);
    segmenter.setDirectorySVM("./data/link_node_svm");
    segmenter.setPointCloudDownsampleValue(0.003);
    segmenter.setHierFeaRatio(3);
    segmenter.setUseVisualization(false);           // upstream: true (PCL viewer, blocks in spin())
    segmenter.setUseCropBox(true);
    segmenter.setCropBoxSize(0.35,0.35,0.35);
    Eigen::Quaternionf base_rotation(0.316470, 0.647486, 0.629978, -0.289372);
    Eigen::Affine3f table_pose_relative_to_camera = Eigen::Translation3f(0.049957, 0.085419, 0.986988) * base_rotation;
    segmenter.setCropBoxPose(table_pose_relative_to_camera);

    segmenter.setUseComputePose(true);
    segmenter.setUseCuda(false);                     // upstream: true
    segmenter.setModeObjRecRANSAC(STANDARD_RECOGNIZE);
    segmenter.setUseObjectPersistence(true);
    segmenter.setUsePreferredOrientation(false);
    segmenter.setPreferredOrientation(base_rotation);
    segmenter.setMinConfidenceObjRecRANSAC(0.15);
    ModelObjRecRANSACParameter node_param(0.05,0.004,0.1,0.1), link_param(0.122,0.004,0.1,0.1);
    segmenter.addModelSymmetricProperty("link_uniform", 180, 180, 90, 90, "z");
    segmenter.addModelSymmetricProperty("node_uniform", 90, 90, 90, 90, "z");
    segmenter.addModel("./data/mesh", "link_uniform", "link", link_param);
    segmenter.addModel("./data/mesh", "node_uniform", "node", node_param);

    segmenter.setUseTableSegmentation(true);
    segmenter.setCropAboveTableBoundary(0.01, 0.5);
    segmenter.setTableSegmentationParameters(0.02,2.0,7500);
    pcl::PCDReader reader;
    pcl::PointCloud<PointT>::Ptr table_cloud(new pcl::PointCloud<PointT>);
    double t0 = now_s();
    if (reader.read("./sample_pcd_data/raw_unsegmented_table.pcd", *table_cloud) != 0) {
        std::cout << "[perception] cannot read table cloud\n"; return 2;
    }
    segmenter.getTableSurfaceFromPointCloud(table_cloud);
    std::cout << "[perception] table cloud: " << table_cloud->size() << " points, table segmentation "
              << (now_s() - t0) << " s\n";

    t0 = now_s();
    segmenter.initializeSemanticSegmentation();
    std::cout << "[perception] initialisation (dictionaries, SVMs, ObjRecRANSAC models): " << (now_s() - t0) << " s\n";

    pcl::PointCloud<PointT>::Ptr scene(new pcl::PointCloud<PointT>);
    if (reader.read("./sample_pcd_data/raw_sample_point_cloud.pcd", *scene) != 0) {
        std::cout << "[perception] cannot read scene cloud\n"; return 2;
    }
    std::cout << "[perception] scene cloud: " << scene->size() << " points\n";

    t0 = now_s();
    pcl::PointCloud<PointLT>::Ptr labels;
    if (!segmenter.segmentPointCloud(scene, labels)) {
        std::cout << "[perception] segmentation FAILED\n"; return 1;
    }
    double t_seg = now_s() - t0;
    std::map<int,int> count;
    for (size_t i = 0; i < labels->size(); ++i) count[labels->points[i].label]++;
    std::cout << "[perception] semantic segmentation: " << labels->size() << " labelled points in " << t_seg << " s;";
    for (std::map<int,int>::const_iterator it = count.begin(); it != count.end(); ++it)
        std::cout << " label " << it->first << ": " << it->second;
    std::cout << "\n";
    pcl::PointCloud<PointT>::Ptr ref(new pcl::PointCloud<PointT>);
    if (reader.read("./sample_pcd_data/segmented_sample_point_cloud.pcd", *ref) == 0)
        std::cout << "[perception] reference foreground cloud bundled by the authors "
                     "(segmented_sample_point_cloud.pcd): " << ref->size() << " points vs "
                  << labels->size() << " here\n";

    t0 = now_s();
    std::vector<ObjectTransformInformation> poses = segmenter.calculateObjTransform(labels);
    double t_pose = now_s() - t0;
    std::cout << "[perception] ObjRecRANSAC pose estimation: " << poses.size() << " objects in " << t_pose << " s\n";
    for (size_t i = 0; i < poses.size(); ++i) {
        const ObjectTransformInformation &p = poses[i];
        std::cout << "[perception]   " << p.transform_name_ << " model=" << p.model_name_
                  << " conf=" << p.confidence_ << " xyz=(" << p.origin_.x() << ", " << p.origin_.y() << ", "
                  << p.origin_.z() << ") q(wxyz)=(" << p.rotation_.w() << ", " << p.rotation_.x() << ", "
                  << p.rotation_.y() << ", " << p.rotation_.z() << ")\n";
    }
    std::cout << "[perception] SUMMARY objects=" << poses.size() << "\n";
    return poses.empty() ? 1 : 0;
}
