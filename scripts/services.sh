#!/system/bin/sh
# services.sh start|stop|status   Home Assistant and the AI server. Each one is restarted if it exits.
# services.sh boot                used by linux-services.rc: start, then stay running
L=/data/linux
. $L/config.sh || exit 1
mkdir -p $L/log $L/pid; chmod 700 $L/log $L/pid; umask 022

# The saved process must really be ours: after a reboot Android reuses the numbers.
alive() { [ -s $L/pid/$1 ] && grep -q "$L/pid/$1;" /proc/$(cat $L/pid/$1)/cmdline 2>/dev/null; }

run() { # name folder command      (no single quotes inside the command)
  alive $1 && { echo "$1 already running"; return; }
  setsid /system/bin/sh -c 'echo $$ > '$L/pid/$1'; while :; do '$L/enter.sh' '$2' /bin/sh -c "'"$3"'" >> '$L/log/$1.log' 2>&1; echo "--- exited, restarting" >> '$L/log/$1.log'; sleep 10; done' </dev/null >/dev/null 2>&1 &
  echo "$1 starting"
}

case $1 in
start)
  # keep the processor awake while the screen is off
  echo linux-services > /sys/power/wake_lock
  # stop charging early, so the battery is not at 100 % all day (Pixel; other phones skip this)
  C=/sys/devices/platform/soc/soc:google,charger
  if [ -w $C/charge_stop_level ]; then
    echo $CHARGE_STOP > $C/charge_stop_level; echo $CHARGE_START > $C/charge_start_level
  else echo "no charge limit files on this phone: set a limit in Android settings"; fi
  # empty logs that have grown over 5 MB
  for f in $L/log/*.log; do [ -f $f ] && [ $(stat -c %s $f) -gt 5000000 ] && : > $f; done
  run ha ha "umask 027; exec python3 -m homeassistant --config /config"
  # 127.0.0.1: only programs on this phone can reach the AI
  if [ -f $L/models/$MODEL ]; then
    run llm llama "cd /app; exec ./llama-server -m /linux/models/$MODEL --host 127.0.0.1 --port 8080 -c $CONTEXT -np 1 -t $THREADS -tb $THREADS_BATCH -b 128 -ub 128 --jinja"
  else echo "model not found: $L/models/$MODEL"; fi ;;
boot)
  # Must not exit: Android stops everything a boot service started when the service itself ends.
  $L/services.sh start > $L/log/boot.log 2>&1
  while :; do sleep 3600; done ;;
stop)
  for n in ha llm; do alive $n && kill -- -$(cat $L/pid/$n) 2>/dev/null && echo "$n stopped"; rm -f $L/pid/$n; done
  echo linux-services > /sys/power/wake_unlock ;;
status)
  for n in ha:8123 llm:8080; do
    if nc -z -w 2 127.0.0.1 ${n#*:}; then echo "${n%:*} up"; else echo "${n%:*} DOWN"; fi
  done ;;
*) echo "usage: services.sh start|stop|status|boot"; exit 1 ;;
esac
