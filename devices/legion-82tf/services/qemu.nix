{
  pkgs,
  ...
}:
{
  # qemu_kvm 只带本机架构（x86_64）的 system 模拟器 + KVM 加速，
  # 体积比完整 pkgs.qemu 小很多。若要跨架构模拟，把它换成 pkgs.qemu。
  environment.systemPackages = with pkgs; [
    qemu_kvm
  ];
}
