# fixes/qq-crash-fixes.nix
#
# =============================================================================
#  QQ (Linux NT) 的两个「一碰就整个进程消失」的崩溃
# =============================================================================
#
# 本文件用一个 LD_PRELOAD shim 同时修两个问题：
#
#   (1) 选中文本瞬间崩溃      → SIGPIPE 被 libbugly 注册成致命信号
#   (2) 点截图（选区）瞬间崩溃 → Xlib 默认 X error handler 遇到 XGetImage 失败直接 exit
#
#
# ── 问题 1：选中文本秒崩（signal 13 / SIGPIPE）────────────────────────────
#
# 症状：
#   [BuglyManager.cpp][fatalHandler][165]_fatal_handler signo:  13
#   +++ trace: ... libc.so.6(__write+0x5d)
#   +++ trace: ... /opt/QQ/qq(+0x39b8621)
#
# 根因链：
#   1. 选中文本时 QQ 会把选中的文本写进一个管道（实测 strace 可见
#        write(<fd>, <选中的文本>, <len>) = -1 EPIPE）；此外 QQ 子进程退出后，
#      主进程也可能往已断开的 socket 写 4 字节控制消息（EPIPE）。
#   2. Linux 上向「读端已全部关闭」的管道/socket 写数据时，内核给写入者发
#      SIGPIPE，而 SIGPIPE 的**默认动作是终止进程**。
#   3. Electron / Node 本来就把 SIGPIPE 设成了 SIG_IGN（栈里可见
#      `node::ResetSignalHandlers`、nspr 都在设），所以写失败只会返回 EPIPE，
#      属于正常错误处理路径。
#   4. 但 QQ 打包的腾讯崩溃上报库 libbugly.so 在 `InitBuglyManager` 里调用
#      `tencent::fatalSetup`，把 SIGPIPE 也注册成了「致命信号」：
#        libbugly.so(tencent::fatalSetup(void (*)(int))+0x101)
#        libbugly.so(InitBuglyManager+0x142)
#      于是任意一次无害的 EPIPE 都会走 fatalHandler → 打印 backtrace → 退出。
#
# 修法：拦截 `sigaction()` / `signal()`，把对 SIGPIPE 的设置一律强制成 SIG_IGN，
#       恢复 Electron 原本的语义（写失败 = EPIPE，不杀进程）。
#
#
# ── 问题 2：点截图 / 选区时崩溃（X Error of failed request: BadMatch）──────
#
# 症状：
#   [5992:...:ERROR:ui/gfx/x/atom_cache.cc:232] Add _NET_WM_WINDOW_TYPE_DOCK ...
#   X Error of failed request:  BadMatch (invalid parameter attributes)
#     Major opcode of failed request:  73 (X_GetImage)
#   → 进程以 exit code 1 结束
#
# 根因：
#   QQ 的截图走 Chromium 的 X11 抓屏路径（XGetImage / XShmGetImage）。在没有
#   GNOME Shell 的环境里（本机是 umbriel / niri + XWayland），对根窗口做
#   XGetImage 会得到 BadMatch。Xlib 在**没有安装自定义错误处理器**时会调用
#   `_XDefaultError`，它打印错误后直接 `exit(1)` —— 于是「截图不可用」升级成
#   「整个 QQ 退出」。
#
# 修法：拦截 `XOpenDisplay()`，每次拿到 Display 后装一个「只返回 0」的
#       X error handler。这样 XGetImage 失败只会返回 NULL，由 Chromium/QQ 自
#       己的错误处理路径接手（截图大概率仍然不可用，但不会再带走整个进程）。
#       注意：这只是把「崩溃」降级成「该功能失败」，并不会让截图变好用。
#
#
# ── 本 fix 做了什么 ──────────────────────────────────────────────────────
# * 用 `$CC` 现编一个约 15KB 的 `libqq-shim.so`（两个 .c 编进同一个 so）。
# * 用 `symlinkJoin` + `wrapProgram` 给 `pkgs.qq` 的启动脚本加
#   `LD_PRELOAD=<shim>`，**不重建 qq 本体**（不重新解包 370MB、不重新
#   patchelf），只编一个 so + 加一层 wrapper；LD_PRELOAD 会被 qq 自带 wrapper
#   前置的 libssh2 保留，也自然继承给所有子进程（renderer / GPU / utility）。
#
#
# ── 验证方法 ─────────────────────────────────────────────────────────────
#   nix build --impure --expr '...'   见下方维护建议里的单测方式
#   或者直接 rebuild 后：
#     * 在聊天记录里拖选文本  → 不再崩
#     * 点截图                → 截图可能失败，但 QQ 不退出
#   临时手工验证（不用 rebuild）：
#     LD_PRELOAD=/nix/store/...-qq-shim/lib/libqq-shim.so qq
#   观察 stderr 不再出现 `FATAL ERROR(signal: 13)` / `X Error of failed request`。
#
#
# ── 维护建议 ─────────────────────────────────────────────────────────────
# * 若 QQ 官方修好了 SIGPIPE（或 bugly 不再接管），这一段可直接删掉，没有副作用。
# * 若腾讯把注册方式改成裸 syscall / `__sigaction`，SIGPIPE 拦截会失效，需要改用
#   seccomp/ptrace 之类手段。
# * X error handler 是**全局**的：如果哪天 Chromium 自己装了会记录日志的 handler，
#   它会在我们之后覆盖，属于正常（我们自己也不需要它生效）。
#
# =============================================================================

{ lib, ... }:
{
  # `lib.mkAfter` 保证本 overlay（QQ 的 symlinkJoin wrapper）在其它 overlay
  # （例如 fixes/nixpkgs-build-regressions.nix 里的 qq nettle_3 修复）之后执行，
  # 使 `prev.qq` 已经是修复版，wrapper 包住的就是修复后的 qq。
  nixpkgs.overlays = lib.mkAfter [
    (
      final: prev:
      let
        shim = final.stdenv.mkDerivation {
          pname = "qq-shim";
          version = "2";
          dontUnpack = true;
          sigpipeSrc = final.writeTextFile {
            name = "qq-sigpipe-ignore.c";
            text = ''
              /* Keep SIGPIPE ignored inside QQ.
               *
               * Tencent's libbugly.so registers SIGPIPE as a fatal signal in
               * InitBuglyManager(), turning any benign EPIPE (write to a pipe
               * or socket whose reader already exited) into an instant abort.
               * Electron/Node deliberately ignore SIGPIPE; restore that.
               */
              #define _GNU_SOURCE
              #include <dlfcn.h>
              #include <signal.h>
              #include <string.h>

              typedef int (*sigaction_fn)(int, const struct sigaction *, struct sigaction *);
              typedef sighandler_t (*signal_fn)(int, sighandler_t);

              int sigaction(int sig, const struct sigaction *act, struct sigaction *oldact)
              {
                  static sigaction_fn real;
                  if (!real)
                      real = (sigaction_fn)dlsym(RTLD_NEXT, "sigaction");
                  if (sig == SIGPIPE && act) {
                      struct sigaction ign;
                      memset(&ign, 0, sizeof ign);
                      ign.sa_handler = SIG_IGN;
                      sigemptyset(&ign.sa_mask);
                      return real(sig, &ign, oldact);
                  }
                  return real(sig, act, oldact);
              }

              sighandler_t signal(int sig, sighandler_t handler)
              {
                  static signal_fn real;
                  if (sig == SIGPIPE)
                      return SIG_IGN;
                  if (!real)
                      real = (signal_fn)dlsym(RTLD_NEXT, "signal");
                  return real(sig, handler);
              }
            '';
          };
          x11Src = final.writeTextFile {
            name = "qq-x11-nonfatal.c";
            text = ''
              /* Make X11 errors non-fatal for QQ.
               *
               * QQ's screenshot uses Chromium's X11 capture path (XGetImage).
               * On XWayland without a GNOME Shell screencast service the
               * request fails with BadMatch, and Xlib's default error handler
               * calls exit(1) -- so "screenshot unavailable" kills the whole
               * process. Install a benign handler on every Display instead:
               * the failed call just returns NULL and QQ's own error path
               * takes over.
               */
              #define _GNU_SOURCE
              #include <dlfcn.h>

              typedef int (*x_error_handler)(void *display, void *event);
              typedef x_error_handler (*x_set_error_handler_fn)(x_error_handler);
              typedef void *(*x_open_display_fn)(const char *name);

              static int qq_ignore_x_error(void *display, void *event)
              {
                  (void)display;
                  (void)event;
                  return 0;
              }

              void *XOpenDisplay(const char *name)
              {
                  static x_open_display_fn real;
                  if (!real)
                      real = (x_open_display_fn)dlsym(RTLD_NEXT, "XOpenDisplay");
                  void *display = real(name);
                  if (display) {
                      x_set_error_handler_fn set_handler =
                          (x_set_error_handler_fn)dlsym(RTLD_DEFAULT, "XSetErrorHandler");
                      if (set_handler)
                          set_handler(qq_ignore_x_error);
                  }
                  return display;
              }
            '';
          };
          buildPhase = ''
            runHook preBuild
            $CC -shared -fPIC -O2 -Wall -Wextra \
              -o libqq-shim.so "$sigpipeSrc" "$x11Src"
            runHook postBuild
          '';
          installPhase = ''
            runHook preInstall
            install -Dm755 libqq-shim.so "$out/lib/libqq-shim.so"
            runHook postInstall
          '';
          meta = {
            description = "LD_PRELOAD shims for QQ: non-fatal SIGPIPE and X11 errors";
            platforms = lib.platforms.linux;
          };
        };
      in
      {
        qq = final.symlinkJoin {
          name = "qq-${prev.qq.version}";
          paths = [ prev.qq ];
          nativeBuildInputs = [ final.makeWrapper ];
          postBuild = ''
            wrapProgram "$out/bin/qq" \
              --set LD_PRELOAD "${shim}/lib/libqq-shim.so"
          '';
          meta = prev.qq.meta // {
            description = (prev.qq.meta.description or "QQ") + " (non-fatal SIGPIPE/X11 wrapper)";
          };
        };
      }
    )
  ];
}
