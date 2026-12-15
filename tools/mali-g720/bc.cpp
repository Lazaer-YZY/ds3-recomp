#define VK_NO_PROTOTYPES
#include "bb/gpu/shim/vk_driver_loader.cpp"
#include <atomic>
#include <unordered_map>
#include <vulkan/vulkan.h>
static BbVkGetInstanceProcAddr real;
static PFN_vkGetDeviceProcAddr gd;
#include <string>
#define FN(n) static PFN_vk##n f##n
FN(CmdBeginRendering);
FN(CreateImage);
FN(CreateImageView);
FN(DestroyImage);
FN(DestroyImageView);
static std::mutex lock;
static std::unordered_map<VkImage, VkExtent2D> images;
static std::unordered_map<VkImageView, VkExtent2D> views;
#include "bc.h"
static VkResult image(VkDevice d, const VkImageCreateInfo *a,
                      const VkAllocationCallbacks *b, VkImage *o) {
  static std::once_flag once;
  unsigned fmt = codec(a->format);
  VkImageCreateInfo ci = *a;
  if (fmt) {
    std::call_once(once, [&] { dec.init(d); });
    if (dec.ready) {
      ci.format = expand(a->format);
      ci.flags &= ~VK_IMAGE_CREATE_BLOCK_TEXEL_VIEW_COMPATIBLE_BIT;
      ci.flags |= VK_IMAGE_CREATE_MUTABLE_FORMAT_BIT |
                  VK_IMAGE_CREATE_EXTENDED_USAGE_BIT;
      if (ci.pNext && ((VkBaseInStructure *)ci.pNext)->sType ==
                          VK_STRUCTURE_TYPE_IMAGE_FORMAT_LIST_CREATE_INFO)
        ci.pNext = ((VkBaseInStructure *)ci.pNext)->pNext;
      a = &ci;
    } else
      fmt = 0;
  }
  auto ret = fCreateImage(d, a, b, o);
  if (ret == VK_SUCCESS) {
    std::lock_guard g(lock);
    if (fmt)
      compressed[*o] = fmt;
    images[*o] = {a->extent.width, a->extent.height};
  }
  return ret;
}
static VkResult view(VkDevice d, const VkImageViewCreateInfo *a,
                     const VkAllocationCallbacks *b, VkImageView *o) {
  VkImageViewCreateInfo ci = *a;
  if (codec(a->format)) {
    std::lock_guard g(lock);
    if (compressed.count(a->image)) {
      ci.format = expand(a->format);
      a = &ci;
    }
  }
  auto ret = fCreateImageView(d, a, b, o);
  if (ret == VK_SUCCESS) {
    std::lock_guard g(lock);
    auto it = images.find(a->image);
    if (it != images.end()) {
      auto e = it->second;
      auto m = a->subresourceRange.baseMipLevel;
      views[*o] = {std::max(1u, e.width >> m), std::max(1u, e.height >> m)};
    }
  }
  return ret;
}
static void di(VkDevice d, VkImage i, const VkAllocationCallbacks *a) {
  {
    std::lock_guard g(lock);
    images.erase(i);
    compressed.erase(i);
  }
  fDestroyImage(d, i, a);
}
static void dv(VkDevice d, VkImageView i, const VkAllocationCallbacks *a) {
  {
    std::lock_guard g(lock);
    views.erase(i);
  }
  fDestroyImageView(d, i, a);
}
// DS3 emits zero-size passes. Restore the common mip extent before PanVK
// computes inclusive tile bounds. Leave nonempty passes untouched.
static void begin(VkCommandBuffer c, const VkRenderingInfo *r) {
  auto a = r->renderArea;
  if (!a.extent.width && !a.extent.height && !a.offset.x && !a.offset.y) {
    VkRenderingInfo fixed = *r;
    VkExtent2D limit = {UINT32_MAX, UINT32_MAX};
    {
      std::lock_guard g(lock);
      auto add = [&](const VkRenderingAttachmentInfo *att) {
        if (!att || !att->imageView)
          return;
        auto it = views.find(att->imageView);
        if (it == views.end()) {
          limit = {0, 0};
          return;
        }
        limit.width = std::min(limit.width, it->second.width);
        limit.height = std::min(limit.height, it->second.height);
      };
      for (unsigned j = 0; j < r->colorAttachmentCount; j++)
        add(r->pColorAttachments + j);
      add(r->pDepthAttachment);
      add(r->pStencilAttachment);
    }
    if (limit.width == UINT32_MAX || !limit.width) {
      fCmdBeginRendering(c, r);
      return;
    }
    fixed.renderArea.extent = limit;
    static std::atomic<int> count{};
    if (count++ < 6)
      fprintf(stderr, "TILE corrected %ux%u\n", fixed.renderArea.extent.width,
              fixed.renderArea.extent.height);
    fCmdBeginRendering(c, &fixed);
    return;
  }
  fCmdBeginRendering(c, r);
}
#ifdef BC7_GBUFFER
#include "spv-hook.h"
#endif
#ifdef TEX_PROBE
#include "tex-probe.h"
#endif
static PFN_vkVoidFunction wrap(const char *name, PFN_vkVoidFunction p) {
  if (!p)
    return p;
#ifdef BC7_GBUFFER
  if (!strcmp(name, "vkCreateShaderModule"))
    return reinterpret_cast<PFN_vkVoidFunction>(createGbufferModule);
#endif
#ifdef TEX_PROBE
  if(!strcmp(name,"vkCmdSetScissorWithCount")||!strcmp(name,"vkCmdSetScissorWithCountEXT")){
    texprobe::sc=(PFN_vkCmdSetScissorWithCount)p;return (PFN_vkVoidFunction)texprobe::clip;}
  if(!strcmp(name,"vkCmdDrawIndexedIndirectCount")||!strcmp(name,"vkCmdDrawIndexedIndirectCountKHR")){
    texprobe::dic=(PFN_vkCmdDrawIndexedIndirectCount)p;return (PFN_vkVoidFunction)texprobe::counted;}
  if(!strcmp(name,"vkCmdDrawIndexedIndirect")){
    texprobe::dii=(PFN_vkCmdDrawIndexedIndirect)p;return (PFN_vkVoidFunction)texprobe::indirect;}
  if(!strcmp(name,"vkCreateSampler"))return (PFN_vkVoidFunction)texprobe::make;
  if(!strcmp(name,"vkDestroySampler"))return (PFN_vkVoidFunction)texprobe::drop;
  if(!strcmp(name,"vkCmdPushDescriptorSetKHR")||!strcmp(name,"vkCmdPushDescriptorSet")){
    texprobe::pushFn=(PFN_vkCmdPushDescriptorSetKHR)p;return (PFN_vkVoidFunction)texprobe::push;}
  if(!strcmp(name,"vkCmdEndRendering")||!strcmp(name,"vkCmdEndRenderingKHR")){
    texprobe::endFn=(PFN_vkCmdEndRendering)p;return (PFN_vkVoidFunction)texprobe::finish;}
  if(!strcmp(name,"vkCmdBeginRendering")||!strcmp(name,"vkCmdBeginRenderingKHR")){
    fCmdBeginRendering=(PFN_vkCmdBeginRendering)p;return (PFN_vkVoidFunction)texprobe::start;}
#endif
#define HOOK(n, h)                                                             \
  if (!strcmp(name, "vk" #n) || !strcmp(name, "vk" #n "KHR")) {                \
    f##n = (PFN_vk##n)p;                                                       \
    return (PFN_vkVoidFunction)h;                                              \
  }
  HOOK(DestroyDevice, shutdownBC)
  HOOK(GetPhysicalDeviceImageFormatProperties2, queryBC)
      HOOK(CmdCopyBufferToImage, upload) HOOK(CreateDevice, create)
          HOOK(CreateImage, image) HOOK(CreateImageView, view)
              HOOK(DestroyImage, di) HOOK(DestroyImageView, dv)
                  HOOK(CmdBeginRendering, begin) return p;
}
static PFN_vkVoidFunction device(VkDevice d, const char *n) {
  return wrap(n, gd(d, n));
}
extern "C" PFN_vkVoidFunction vkGetInstanceProcAddr(VkInstance i,
                                                    const char *n) {
  static std::once_flag once;
  std::call_once(once, [] {
    const char *driver = getenv("BB_VULKAN_DRIVER");
    if (!driver)
      return;
    std::string path(driver);
    auto sep = path.rfind('/');
    if (sep == std::string::npos)
      return;
    path.resize(sep + 1);
    path += "libvulkan_panfrost.so";
    auto lib = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
    auto h = lib ? dlsym(lib, "HMI") : nullptr;
    if (h)
      real = OpenHal(h, path.c_str());
  });
  if (!real)
    return nullptr;
  if (i && !fGetPhysicalDeviceMemoryProperties)
    fGetPhysicalDeviceMemoryProperties =
        (PFN_vkGetPhysicalDeviceMemoryProperties)real(
            i, "vkGetPhysicalDeviceMemoryProperties");
  auto p = real(i, n);
  if (!strcmp(n, "vkGetInstanceProcAddr"))
    return (PFN_vkVoidFunction)vkGetInstanceProcAddr;
  if (!strcmp(n, "vkGetDeviceProcAddr") && p) {
    gd = (PFN_vkGetDeviceProcAddr)p;
    return (PFN_vkVoidFunction)device;
  }
  return wrap(n, p);
}
