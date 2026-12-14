# 把目录换成指向 NOCOW 子卷的软链接。
#
# NOCOW 只在「之后新建的文件」上生效，所以不能就地 chattr +C：
# 先把内容复制进已经关闭 CoW 的子卷，再把源目录替换成指向它的软链接。
#
# NOCOW 子卷是独立子卷，btrfs 快照不会包含嵌套子卷，因此不存在共享 extent，
# 既不会让 NOCOW 退回 CoW，也不会把快照的数据改掉。
#
# 用法：nocow <id> <source> <target>
#   id      唯一字符串，作为 target 下的子目录名，例如 moe.sable.client@data
#   source  期望是 NOCOW 的目录
#   target  已关闭 CoW 的 btrfs 子卷位置

id=${1:?usage: nocow <id> <source> <target>}
source=${2:?usage: nocow <id> <source> <target>}
target=${3:?usage: nocow <id> <source> <target>}

dest="$target/$id"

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

mkdir -p -- "$dest"

# 目录是 root 建的，属主要跟着源目录走，否则真正的写入方（普通用户）进不去
if [ -e "$source" ]; then
  chown --reference="$source" -- "$dest"
fi

# 把已有内容复制进去。--reflink=never 是必须的：btrfs 允许跨子卷 reflink，
# 一旦共享 extent 就又变回 CoW 了。
if [ -d "$source" ]; then
  cp -a --reflink=never -- "$source/." "$dest/"
  rm -rf -- "$source"
fi

# 用软链接替换源目录。数据在 NOCOW 子卷里，软链接本身只是个普通 inode。
mkdir -p -- "$(dirname -- "$source")"
ln -s -- "$dest" "$source"
