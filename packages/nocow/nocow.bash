# 把目录接到 NOCOW 子卷上。
#
# NOCOW 只在「之后新建的文件」上生效，所以不能就地 chattr +C：
# 先把内容复制进已经关闭 CoW 的子卷，再把 source 接过去。
#
# 两种接法：
#   link  （默认）把 source 换成指向 target/<id> 的软链接
#   mount       把 target/<id> bind mount 到 source 上（挂载由 systemd 完成）
# flatpak 沙箱的 RESOLVE_BENEATH 会拒绝绝对软链接，那种场景用 mount。
#
# NOCOW 子卷是独立子卷，btrfs 快照不包含嵌套子卷，因此不存在共享 extent，
# 既不会让 NOCOW 退回 CoW，也不会把快照的数据改掉。
#
# 用法：nocow <id> <source> <target> [link|mount]
#   id      唯一字符串，作为 target 下的子目录名，例如 moe.sable.client@data
#   source  期望是 NOCOW 的目录
#   target  已关闭 CoW 的 btrfs 子卷位置
#   mode    link（默认）或 mount

id=${1:?usage: nocow <id> <source> <target> [link|mount]}
source=${2:?usage: nocow <id> <source> <target> [link|mount]}
target=${3:?usage: nocow <id> <source> <target> [link|mount]}
mode=${4:-link}

# 去掉路径末尾的 /，否则 ln -s 会把它当成已存在的目录而报错
strip_trailing_slash() {
  local p=$1
  while [ "${p%/}" != "$p" ] && [ "$p" != "/" ]; do
    p=${p%/}
  done
  printf '%s' "$p"
}

id=$(strip_trailing_slash "$id")
source=$(strip_trailing_slash "$source")
target=$(strip_trailing_slash "$target")

dest="$target/$id"

case "$mode" in
  link | mount) ;;
  *)
    echo "nocow: unknown mode: $mode (expected link or mount)" >&2
    exit 1
    ;;
esac

# 建好 dest 并把 source 的内容复制进去。
# 属主只在「dest 是我们新建的」时跟着源目录走：开机时 source 只是个空的挂载点
# 目录（root 所有），照着它 chown 会把 dest 改成 root，反而把用户锁在外面。
copy_contents() {
  if [ ! -d "$dest" ]; then
    mkdir -p -- "$dest"
    if [ -e "$source" ]; then
      chown --reference="$source" -- "$dest"
    fi
  fi

  # --reflink=never 是必须的：btrfs 允许跨子卷 reflink，一旦共享 extent
  # 就又变回 CoW 了。
  if [ -d "$source" ]; then
    cp -a --reflink=never -- "$source/." "$dest/"
  fi
}

if [ "$mode" = "link" ]; then
  # 已经是软链接且指向目标，说明做过了
  if [ -L "$source" ] && [ "$(readlink -f -- "$source")" = "$(readlink -f -- "$dest")" ]; then
    echo "nocow: $source -> $dest: already done"
    exit 0
  fi

  # 源目录是软链接但指向别处，不能猜，报错退出
  if [ -L "$source" ]; then
    echo "nocow: $source is a symlink to $(readlink -- "$source"), not $dest" >&2
    exit 1
  fi

  copy_contents

  # 软链接本身记着创建者的 uid，root 建的会是 root，改回源目录的属主
  if [ -e "$source" ]; then
    owner=$(stat -c '%u:%g' -- "$source")
  else
    owner=$(stat -c '%u:%g' -- "$(dirname -- "$source")")
  fi

  rm -rf -- "$source"
  mkdir -p -- "$(dirname -- "$source")"
  ln -s -- "$dest" "$source"
  chown -h "$owner" -- "$source"
else
  if mountpoint -q -- "$source"; then
    echo "nocow: $dest is already bind-mounted on $source"
    exit 0
  fi

  # 之前用 link 模式做过会留下一个软链接，先拆掉
  if [ -L "$source" ]; then
    if [ "$(readlink -f -- "$source")" != "$(readlink -f -- "$dest")" ]; then
      echo "nocow: $source is a symlink to $(readlink -- "$source"), not $dest" >&2
      exit 1
    fi
    rm -f -- "$source"
  fi

  copy_contents

  # 内容已经在 dest 里，先把原来的文件删掉，免得它们一直压在挂载点下面占空间
  if [ -d "$source" ]; then
    shopt -s dotglob nullglob
    leftovers=("$source"/*)
    shopt -u dotglob nullglob
    if [ "${#leftovers[@]}" -gt 0 ]; then
      rm -rf -- "${leftovers[@]}"
    fi
  fi

  mkdir -p -- "$source"

  # 挂载本身交给 systemd（funkcia.os.nocow 会把这条路径声明成 fileSystems 的
  # bind mount），这里只负责把数据和挂载点准备好。
  echo "nocow: $dest is ready, $source will be bind-mounted by systemd"
fi
