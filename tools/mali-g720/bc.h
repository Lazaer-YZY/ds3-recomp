#include "shader.h"
// One logical device and one upload queue in DS3 Recomp.
static std::unordered_map<VkImage, unsigned> compressed;
static unsigned codec(VkFormat f) {
  switch (int(f)) {
  case 131:
  case 132:
  case 133:
  case 134:
    return 1;
  case 139:
    return 4;
  case 141:
    return 5;
  case 143:
    return 6;
  case 145:
  case 146:
    return 7;
  default:
    return 0;
  }
}
static VkFormat expand(VkFormat f) {
  if (f == 143)
    return VK_FORMAT_R16G16B16A16_SFLOAT;
  return !codec(f)                            ? f
         : (f == 132 || f == 134 || f == 146) ? VK_FORMAT_R8G8B8A8_SRGB
                                              : VK_FORMAT_R8G8B8A8_UNORM;
}
FN(CmdCopyBufferToImage);
FN(GetPhysicalDeviceMemoryProperties);
FN(CreateDevice);
static VkPhysicalDeviceMemoryProperties props;
static VkResult create(VkPhysicalDevice p, const VkDeviceCreateInfo *a,
                       const VkAllocationCallbacks *b, VkDevice *d) {
  if (fGetPhysicalDeviceMemoryProperties)
    fGetPhysicalDeviceMemoryProperties(p, &props);
  return fCreateDevice(p, a, b, d);
}
#define FUN(n) PFN_vk##n n
struct Decoder {
  VkBuffer in, out;
  VkDeviceMemory im, om;
  VkPipelineLayout layout;
  VkPipeline pipeline;
  VkDescriptorSetLayout desc;
  FUN(CmdPipelineBarrier);
  FUN(CmdBindPipeline);
  FUN(CmdUpdateBuffer);
  FUN(CmdCopyBuffer);
  FUN(CmdPushDescriptorSetKHR);
  FUN(CmdDispatch);
  static constexpr uint32_t size = 16 << 20;
  bool ready = false;
  void init(VkDevice d) {
#define GET(n) auto n = (PFN_vk##n)gd(d, "vk" #n)
#define LOAD(n)                                                                \
  n = (PFN_vk##n)gd(d, "vk" #n);                                               \
  if (!n) {                                                                    \
    fprintf(stderr, "BC missing " #n "\n");                                    \
    return;                                                                    \
  }
#define OK(call)                                                               \
  if (auto err = (call); err != VK_SUCCESS) {                                  \
    fprintf(stderr, "BC init %d line %d\n", err, __LINE__);                    \
    return;                                                                    \
  }
    LOAD(CmdPipelineBarrier)
    LOAD(CmdBindPipeline) LOAD(CmdUpdateBuffer) LOAD(CmdCopyBuffer)
        LOAD(CmdPushDescriptorSetKHR) LOAD(CmdDispatch) GET(CreateBuffer);
    GET(GetBufferMemoryRequirements);
    GET(AllocateMemory);
    GET(BindBufferMemory);
    GET(CreateDescriptorSetLayout);
    GET(CreatePipelineLayout);
    GET(CreateShaderModule);
    GET(CreateComputePipelines);
    GET(DestroyShaderModule);
    for (int j = 0; j < 2; j++) {
      VkBuffer &buf = j ? out : in;
      VkDeviceMemory &mem = j ? om : im;
      VkBufferCreateInfo bi{VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO};
      bi.size = size;
      bi.usage = VK_BUFFER_USAGE_STORAGE_BUFFER_BIT |
                 VK_BUFFER_USAGE_TRANSFER_SRC_BIT |
                 VK_BUFFER_USAGE_TRANSFER_DST_BIT;
      OK(CreateBuffer(d, &bi, nullptr, &buf))
      VkMemoryRequirements req;
      GetBufferMemoryRequirements(d, buf, &req);
      uint32_t idx = __builtin_ctz(req.memoryTypeBits);
      for (unsigned k = 0; k < props.memoryTypeCount; k++)
        if ((req.memoryTypeBits & (1u << k)) &&
            (props.memoryTypes[k].propertyFlags &
             VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT)) {
          idx = k;
          break;
        }
      VkMemoryAllocateInfo ai{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO, nullptr,
                              req.size, idx};
      OK(AllocateMemory(d, &ai, nullptr, &mem))
      OK(BindBufferMemory(d, buf, mem, 0))
    }
    VkDescriptorSetLayoutBinding bindings[2]{};
    for (unsigned k = 0; k < 2; k++)
      bindings[k] = {k, VK_DESCRIPTOR_TYPE_STORAGE_BUFFER, 1,
                     VK_SHADER_STAGE_COMPUTE_BIT, nullptr};
    VkDescriptorSetLayoutCreateInfo di{
        VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO, nullptr,
        VK_DESCRIPTOR_SET_LAYOUT_CREATE_PUSH_DESCRIPTOR_BIT_KHR, 2, bindings};
    OK(CreateDescriptorSetLayout(d, &di, nullptr, &desc))
    VkPipelineLayoutCreateInfo li{VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
                                  nullptr, 0, 1, &desc};
    OK(CreatePipelineLayout(d, &li, nullptr, &layout))
    VkShaderModuleCreateInfo si{VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
                                nullptr, 0, sizeof(code),
                                (const uint32_t *)code};
    VkShaderModule shader;
    OK(CreateShaderModule(d, &si, nullptr, &shader))
    VkComputePipelineCreateInfo ci{
        VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO};
    ci.layout = layout;
    ci.stage = {VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
                nullptr,
                0,
                VK_SHADER_STAGE_COMPUTE_BIT,
                shader,
                "main"};
    OK(CreateComputePipelines(d, VK_NULL_HANDLE, 1, &ci, nullptr, &pipeline))
    DestroyShaderModule(d, shader, nullptr);
    ready = true;
    fprintf(stderr, "BC GPU ready\n");
  }
  void sync(VkCommandBuffer c) {
    VkMemoryBarrier m{VK_STRUCTURE_TYPE_MEMORY_BARRIER, nullptr,
                      VK_ACCESS_MEMORY_WRITE_BIT,
                      VK_ACCESS_MEMORY_READ_BIT | VK_ACCESS_MEMORY_WRITE_BIT};
    CmdPipelineBarrier(c, VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,
                       VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, 0, 1, &m, 0, nullptr,
                       0, nullptr);
  }
  void upload(VkCommandBuffer c, VkBuffer src, VkImage dst, VkImageLayout l,
              VkBufferImageCopy r, unsigned fmt) {
    auto w = r.imageExtent.width, h = r.imageExtent.height;
    auto pitch = ((r.bufferRowLength ? r.bufferRowLength : w) + 3) / 4;
    auto rows = ((r.bufferImageHeight ? r.bufferImageHeight : h) + 3) / 4;
    auto bytes = fmt == 1 || fmt == 4 ? 8u : 16u;
    auto stride = pitch * bytes;
    if (!stride || !w || !h || w > size / 16 || stride > size - 16) {
      fprintf(stderr, "BC bad region\n");
      return;
    }
    unsigned chunk =
        4 * std::min((size - 16) / stride, size / ((fmt == 6 ? 32 : 16) * w));
    auto orig = r;
    r.bufferOffset = 0;
    r.bufferRowLength = r.bufferImageHeight = 0;
    r.imageSubresource.layerCount = 1;
    r.imageExtent.depth = 1;
    for (unsigned z = 0; z < orig.imageExtent.depth; z++)
      for (unsigned layer = 0; layer < orig.imageSubresource.layerCount;
           layer++)
        for (unsigned y = 0; y < h; y += chunk) {
          auto height = std::min(chunk, h - y);
          r.imageExtent.height = height;
          r.imageOffset.y = orig.imageOffset.y + y;
          r.imageOffset.z = orig.imageOffset.z + z;
          r.imageSubresource.baseArrayLayer =
              orig.imageSubresource.baseArrayLayer + layer;
          uint32_t head[] = {w, height, pitch, fmt};
          VkBufferCopy region{
              orig.bufferOffset +
                  VkDeviceSize(stride) * ((layer + z) * rows + y / 4),
              16, ((height - 1) / 4) * stride + ((w + 3) / 4) * bytes};
          sync(c);
          CmdUpdateBuffer(c, in, 0, 16, head);
          CmdCopyBuffer(c, src, in, 1, &region);
          sync(c);
          CmdBindPipeline(c, VK_PIPELINE_BIND_POINT_COMPUTE, pipeline);
          VkDescriptorBufferInfo b[] = {{in, 0, size}, {out, 0, size}};
          VkWriteDescriptorSet writes[2]{};
          for (unsigned k = 0; k < 2; k++)
            writes[k] = {VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
                         nullptr,
                         VK_NULL_HANDLE,
                         k,
                         0,
                         1,
                         VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
                         nullptr,
                         b + k};
          CmdPushDescriptorSetKHR(c, VK_PIPELINE_BIND_POINT_COMPUTE, layout, 0,
                                  2, writes);
          CmdDispatch(c, (w + 7) / 8, (height + 7) / 8, 1);
          sync(c);
          fCmdCopyBufferToImage(c, out, dst, l, 1, &r);
        }
  }
} dec;
static void upload(VkCommandBuffer c, VkBuffer src, VkImage dst,
                   VkImageLayout l, uint32_t n, const VkBufferImageCopy *r) {
  unsigned fmt = 0;
  {
    std::lock_guard g(lock);
    auto it = compressed.find(dst);
    if (it != compressed.end())
      fmt = it->second;
  }
  if (!fmt) {
    fCmdCopyBufferToImage(c, src, dst, l, n, r);
    return;
  }
  static std::atomic<unsigned> totals[8]{};
  unsigned k = ++totals[fmt];
  if (k <= 2 || k % 100 == 0)
    fprintf(stderr, "BC%u upload %u %ux%u regions %u\n", fmt, k,
            r->imageExtent.width, r->imageExtent.height, n);
  for (unsigned i = 0; i < n; i++)
    dec.upload(c, src, dst, l, r[i], fmt);
}

FN(DestroyDevice);
static void releaseBC(VkDevice d) {
  GET(DestroyBuffer);
  GET(FreeMemory);
  GET(DestroyPipeline);
  GET(DestroyPipelineLayout);
  GET(DestroyDescriptorSetLayout);
  DestroyPipeline(d, dec.pipeline, nullptr);
  DestroyPipelineLayout(d, dec.layout, nullptr);
  DestroyDescriptorSetLayout(d, dec.desc, nullptr);
  DestroyBuffer(d, dec.in, nullptr);
  DestroyBuffer(d, dec.out, nullptr);
  FreeMemory(d, dec.im, nullptr);
  FreeMemory(d, dec.om, nullptr);
}
static void shutdownBC(VkDevice d, const VkAllocationCallbacks *a) {
  if (dec.ready)
    releaseBC(d);
  fDestroyDevice(d, a);
}
FN(GetPhysicalDeviceImageFormatProperties2);
static VkResult queryBC(VkPhysicalDevice p,
                        const VkPhysicalDeviceImageFormatInfo2 *info,
                        VkImageFormatProperties2 *out) {
  auto q = *info;
  if (codec(q.format) && q.tiling == VK_IMAGE_TILING_OPTIMAL &&
      (q.usage & VK_IMAGE_USAGE_TRANSFER_DST_BIT) &&
      (q.usage & VK_IMAGE_USAGE_SAMPLED_BIT)) {
    q.format = expand(q.format);
    q.flags &= ~VK_IMAGE_CREATE_BLOCK_TEXEL_VIEW_COMPATIBLE_BIT;
    q.flags |=
        VK_IMAGE_CREATE_EXTENDED_USAGE_BIT | VK_IMAGE_CREATE_MUTABLE_FORMAT_BIT;
  }
  return fGetPhysicalDeviceImageFormatProperties2(p, &q, out);
}
