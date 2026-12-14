#!/system/bin/sh

while [ ! -f /tmp/fastbootd.ready ]; do
    sleep 0.1;
done

exec /system/bin/fastbootd;
