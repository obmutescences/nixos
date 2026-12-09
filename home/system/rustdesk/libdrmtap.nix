{ lib, stdenv, fetchFromGitHub, meson, ninja, pkg-config, patchelf, libdrm, libglvnd, mesa }:

stdenv.mkDerivation (finalAttrs: {
  pname = "libdrmtap";
  version = "0.6.1";

  src = fetchFromGitHub {
    owner = "rustdesk-org";
    repo = "libdrmtap";
    rev = "12600215d37ae66417a8dcef1e56c01ccf2933ac";
    hash = "sha256-GIUlV15ihiZ1sler4YZCCWpWRixRPVyPzCYBFILVX5o=";
  };

  nativeBuildInputs = [ meson ninja pkg-config patchelf ];
  buildInputs = [ libdrm libglvnd ];

  # RustDesk 注入 root --service 的进程内读 scanout 用，不再需要 setcap helper。
  # helper=disabled 会把 fork/exec 路径从 .so 里彻底编译掉。
  mesonFlags = [
    "-Dhelper=disabled"
    "-Degl=enabled"
  ];

  # dlopen 进 root 进程时 /usr/lib 不存在，NEEDED 和内部 dlopen(libEGL.so.1)
  # 都依赖 RUNPATH，显式写入 store 路径。
  postFixup = ''
    for so in "$out"/lib/libdrmtap.so.*; do
      [ -f "$so" ] || continue
      patchelf --set-rpath "${lib.makeLibraryPath [ libdrm libglvnd mesa ]}" "$so"
    done
  '';

  meta = {
    description = "DRM/KMS scanout capture library used by RustDesk";
    homepage = "https://github.com/rustdesk-org/libdrmtap";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
})
