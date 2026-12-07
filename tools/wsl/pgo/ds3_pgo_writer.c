/* The profile writer linked into the instrumented game-code library (tools/wsl/aot_ds3_o2_pgo_gen.sh).
 * An Android app is killed, never exits, so the runtime's atexit dump never runs: a constructor starts a detached thread that
 * writes the counters every DS3_PGO_INTERVAL seconds (default 20; DS3_PGO_FILE is the profile path pattern).
 *
 * The file name has no %m: with %m the runtime merges the file's old counters into the live ones before each write, which doubles
 * everything on the second write of one process. Without it each write replaces the file with the process's totals so far. The default
 * pattern has %p (the pid), so every game process makes its own file; llvm-profdata merges them (tools/wsl/pgo_merge.sh).
 * A kill during a write leaves a torn file; the previous snapshot is gone then. Merge each run's last file only when it passes
 * `llvm-profdata show`.
 * Not instrumented itself (compiled by the script without -fprofile-generate), built with the NDK clang. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#ifndef DS3_PGO_DEFAULT_FILE
#define DS3_PGO_DEFAULT_FILE "/data/data/com.lazaer.ds3/files/pgo/ds3-%p.profraw"
#endif

extern void __llvm_profile_set_filename(const char* name);
extern int __llvm_profile_write_file(void);

/* The profile runtime registers its exit dump with atexit(). Android's libc does not export atexit (each library gets a hidden
 * copy from crtbegin_so.o, and this library is linked by ld.lld without the CRT), so the first load failed: "cannot locate symbol
 * atexit" (q231t, 2026-12-02). The same thing here, hidden: registered with no DSO handle, it would run at process exit, which an
 * Android app never reaches anyway. */
extern int __cxa_atexit(void (*fn)(void*), void* arg, void* dso);
static void call_exit_fn(void* f) { ((void (*)(void))f)(); }
__attribute__((visibility("hidden"))) int atexit(void (*f)(void)) { return __cxa_atexit(call_exit_fn, (void*)f, NULL); }

static void say(const char* fmt, ...) {
  char line[512];
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(line, sizeof line, fmt, ap);
  va_end(ap);
  /* liblog by dlsym: the library has no DT_NEEDED on it. */
  int (*lp)(int, const char*, const char*, ...) = (int (*)(int, const char*, const char*, ...))dlsym(RTLD_DEFAULT, "__android_log_print");
  if (lp) lp(4 /* ANDROID_LOG_INFO */, "ds3pgo", "%s", line);
  fprintf(stderr, "ds3pgo: %s\n", line);
}

static void mkdirs(char* path) {
  for (char* p = path + 1; *p; p++)
    if (*p == '/') { *p = 0; mkdir(path, 0771); *p = '/'; }
}

static void* writer(void* arg) {
  (void)arg;
  const char* file = getenv("DS3_PGO_FILE");
  if (!file || !*file) file = DS3_PGO_DEFAULT_FILE;
  const char* iv = getenv("DS3_PGO_INTERVAL");
  int interval = iv && atoi(iv) > 0 ? atoi(iv) : 20;
  char dir[1024];
  snprintf(dir, sizeof dir, "%s", file);
  char* slash = 0;
  for (char* p = dir; *p; p++) if (*p == '/') slash = p;
  if (slash) { *slash = 0; mkdirs(dir); mkdir(dir, 0771); }
  __llvm_profile_set_filename(file);
  say("profile writer started: %s every %d s", file, interval);
  int first = 1;
  for (;;) {
    struct timespec ts = {interval, 0};
    nanosleep(&ts, 0);
    int rc = __llvm_profile_write_file();
    if (first && rc == 0) { say("first profile write ok"); first = 0; }
    else if (rc != 0) say("profile write failed (%d)", rc);
  }
  return 0;
}

__attribute__((constructor)) static void ds3_pgo_start(void) {
  pthread_t t;
  pthread_attr_t a;
  pthread_attr_init(&a);
  pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
  if (pthread_create(&t, &a, writer, 0) != 0) say("cannot start the profile writer thread");
}
