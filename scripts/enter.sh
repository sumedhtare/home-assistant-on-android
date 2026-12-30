#!/system/bin/sh
# Runs a command inside one of the Linux folders.
# usage: enter.sh <folder> [command...]     example: enter.sh ha /bin/sh
# The mounts are private to this command and disappear when it ends.
L=/data/linux
[ -f $L/config.sh ] && . $L/config.sh
[ -n "$1" ] || { echo "usage: enter.sh <folder> [command...]"; exit 1; }
R=$L/$1; shift
[ -d "$R/etc" ] || { echo "no Linux folder at $R"; exit 1; }
export L R TIMEZONE DNS
exec unshare -m /system/bin/sh -c '
mount --make-rprivate / 2>/dev/null || mount -o rprivate none / || exit 1
mkdir -p $R/dev $R/proc $R/sys $R/tmp $R/run $R/linux
mount --bind /dev $R/dev && mount --bind /dev/pts $R/dev/pts && mount -t proc proc $R/proc && mount --bind /sys $R/sys || exit 1
mkdir -p /dev/shm 2>/dev/null; mount -t tmpfs -o mode=1777 tmpfs $R/dev/shm
mount -t tmpfs -o mode=755 tmpfs $R/run
mount --bind $L $R/linux
rm -f $R/etc/resolv.conf; for d in ${DNS:-1.1.1.1}; do echo "nameserver $d"; done > $R/etc/resolv.conf
[ $# -gt 0 ] || set -- /bin/sh -l
exec env -i HOME=/root TERM=xterm LANG=C.UTF-8 TZ=${TIMEZONE:-Etc/UTC} PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin chroot $R "$@"
' sh "$@"
