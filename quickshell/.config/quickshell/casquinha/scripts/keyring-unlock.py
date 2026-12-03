#!/usr/bin/env python3
# Unlocks the running gnome-keyring's login keyring with the password read
# on stdin (the lock screen passes the one it just accepted). The login
# keyring holds the other keyrings' passwords, so they unlock with it.
#
# `gnome-keyring-daemon --unlock` can't do this: it starts a second daemon.
# This is the call Seahorse makes (gnome-keyring's private D-Bus method).
import sys

import dbus

password = sys.stdin.buffer.read()
if not password:
    sys.exit(1)

bus = dbus.SessionBus()
service = bus.get_object("org.freedesktop.secrets", "/org/freedesktop/secrets")
_, session = service.OpenSession("plain", dbus.String("", variant_level=1), dbus_interface="org.freedesktop.Secret.Service")
secret = dbus.Struct((session, dbus.ByteArray(b""), dbus.ByteArray(password), "text/plain"), signature="oayays")
service.UnlockWithMasterPassword(
    dbus.ObjectPath("/org/freedesktop/secrets/collection/login"),
    secret,
    dbus_interface="org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface",
)
