// DS3 Recomp loads the selected wrapper into its game process before loading the HAL.
// Keep the settings local to this driver.
#include <cstdlib>
#include <cstdio>
__attribute__((constructor)) static void configureG720() {
  // DS3 sets the segment flag to zero before loading the driver.
  setenv("DS3_HOIST_SEGMENT", "1", 1);
  setenv("BB_RO_MERGE", "1", 0);
  setenv("BB_HOIST_SPLIT_MULT", "6", 0);
  setenv("BB_VK_SEGMENT_KB", "128", 0);
  fprintf(stderr, "G720 BC6: prepass=%s ro_merge=%s split=%s segment_kb=%s\n",
          getenv("DS3_HOIST_SEGMENT"), getenv("BB_RO_MERGE"),
          getenv("BB_HOIST_SPLIT_MULT"), getenv("BB_VK_SEGMENT_KB"));
  // Preserve the one-frame limit. Convert a pending GPU copy only when read.
  setenv("DS3_COPY_DEST_IMAGE", "1", 0);
  fprintf(stderr, "G720 BC6: copy_dest_image=%s\n", getenv("DS3_COPY_DEST_IMAGE"));
  // DS3 v42 sets a default gap of 30 before it loads this wrapper.
  setenv("DS3_CLUSTER_CULL_MORE", "1", 0);
  setenv("DS3_CLUSTER_CULL_GAP", "8", 1);
  setenv("DS3_GSR2_FP16", "1", 0);
  fprintf(stderr, "G720 BC6: cull_more=%s gap=%s gsr2_fp16=%s\n",
          getenv("DS3_CLUSTER_CULL_MORE"), getenv("DS3_CLUSTER_CULL_GAP"), getenv("DS3_GSR2_FP16"));
  setenv("PANVK_KBASE_GPU_SEMAPHORE_WAITS", "0", 0);
  setenv("DS3_DRIVER_CACHE", "0", 0);
  setenv("DS3_PIPELINE_SEED", "0", 0);
  fprintf(stderr, "G720 BC6: PanVK semaphore waits=%s driver cache=%s seed=%s\n",
          getenv("PANVK_KBASE_GPU_SEMAPHORE_WAITS"), getenv("DS3_DRIVER_CACHE"),
          getenv("DS3_PIPELINE_SEED"));
}
#include "bc.cpp"
