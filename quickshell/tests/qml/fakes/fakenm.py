#!/usr/bin/env python3
"""A pretend NetworkManager on a private bus: the shell's real Wi-Fi code runs against it, and no test touches the real one.

    fakenm.py LOG      writes one JSON line per thing it was asked to do (`{"did": "add", "ssid": ..., "psk": ...}`)

Networks: Studio (in use, saved), Library (saved, but its saved password is old), AT&T $Home (new, password "right-one-26"),
Cafe (open), Office (needs a user name). A wrong password is answered as the real one does: the link fails for want of secrets.
"""
import json
import os
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

NM = "org.freedesktop.NetworkManager"
ROOT = "/org/freedesktop/NetworkManager"
PROPS = "org.freedesktop.DBus.Properties"
RIGHT = "right-one-26"
LOG = open(sys.argv[1], "a", buffering=1)
O = dbus.ObjectPath
NONE = O("/")


def did(what, **more):
    LOG.write(json.dumps({"did": what, **more}) + "\n")


class Thing(dbus.service.Object):
    """An object whose properties are a dict per interface."""

    def __init__(self, bus, path, props):
        super().__init__(bus, path)
        self.path, self.props = O(path), props

    @dbus.service.method(PROPS, in_signature="ss", out_signature="v")
    def Get(self, iface, name):
        return self.props[iface][name]

    @dbus.service.method(PROPS, in_signature="s", out_signature="a{sv}")
    def GetAll(self, iface):
        return self.props.get(iface, {})

    @dbus.service.method(PROPS, in_signature="ssv")
    def Set(self, iface, name, value):
        did("set", name=str(name), value=str(value))
        self.put(iface, **{name: value})

    @dbus.service.signal(PROPS, signature="sa{sv}as")
    def PropertiesChanged(self, iface, changed, gone):
        pass

    def put(self, iface, **changed):
        self.props[iface].update(changed)
        self.PropertiesChanged(iface, dbus.Dictionary(changed, signature="sv"), dbus.Array([], signature="s"))


class Point(Thing):
    def __init__(self, bus, n, ssid, strength, kind):
        flags = {"open": 0, "psk": 0x100 | 0x8 | 0x80, "eap": 0x200 | 0x8 | 0x80}[kind]
        super().__init__(bus, f"{ROOT}/AccessPoint/{n}", {f"{NM}.AccessPoint": {
            "Ssid": dbus.ByteArray(ssid.encode()), "Strength": dbus.Byte(strength), "Flags": dbus.UInt32(0 if kind == "open" else 1),
            "WpaFlags": dbus.UInt32(0), "RsnFlags": dbus.UInt32(flags), "Mode": dbus.UInt32(2), "Frequency": dbus.UInt32(5180),
            "HwAddress": f"02:00:00:00:00:{n:02x}", "MaxBitrate": dbus.UInt32(540000), "LastSeen": dbus.Int32(1), "Bandwidth": dbus.UInt32(80)}})
        self.ssid = ssid


class Saved(Thing):
    count = 0

    def __init__(self, nm, settings):
        Saved.count += 1
        self.nm, self.settings = nm, settings
        settings["connection"].setdefault("uuid", f"0000-{Saved.count}")
        super().__init__(nm.bus, f"{ROOT}/Settings/{Saved.count}", {f"{NM}.Settings.Connection": {"Unsaved": False, "Flags": dbus.UInt32(0), "Filename": ""}})

    @property
    def ssid(self):
        return bytes(self.settings["802-11-wireless"]["ssid"]).decode()

    @property
    def psk(self):
        return str(self.settings.get("802-11-wireless-security", {}).get("psk", ""))

    @dbus.service.method(f"{NM}.Settings.Connection", out_signature="a{sa{sv}}")
    def GetSettings(self):
        return {k: dbus.Dictionary({a: b for a, b in v.items() if a != "psk"}, signature="sv") for k, v in self.settings.items()}

    @dbus.service.method(f"{NM}.Settings.Connection", in_signature="s", out_signature="a{sa{sv}}")
    def GetSecrets(self, name):
        return {name: dbus.Dictionary({"psk": self.psk}, signature="sv")}

    def change(self, settings):
        self.settings = {str(k): dict(v) for k, v in settings.items()}
        did("update", ssid=self.ssid, psk=self.psk)
        self.Updated()

    @dbus.service.method(f"{NM}.Settings.Connection", in_signature="a{sa{sv}}")
    def Update(self, settings):
        self.change(settings)

    @dbus.service.method(f"{NM}.Settings.Connection", in_signature="a{sa{sv}}")
    def UpdateUnsaved(self, settings):
        self.change(settings)

    @dbus.service.method(f"{NM}.Settings.Connection", in_signature="a{sa{sv}}ua{sv}", out_signature="a{sv}")
    def Update2(self, settings, flags, args):
        if settings:
            self.change(settings)
        return dbus.Dictionary({}, signature="sv")

    @dbus.service.method(f"{NM}.Settings.Connection")
    def Save(self):
        pass

    @dbus.service.method(f"{NM}.Settings.Connection")
    def ClearSecrets(self):
        pass

    @dbus.service.method(f"{NM}.Settings.Connection")
    def Delete(self):
        did("forget", ssid=self.ssid)
        self.nm.dropped(self)

    @dbus.service.signal(f"{NM}.Settings.Connection")
    def Updated(self):
        pass

    @dbus.service.signal(f"{NM}.Settings.Connection")
    def Removed(self):
        pass


class Settings(Thing):
    def __init__(self, nm):
        self.nm = nm
        super().__init__(nm.bus, f"{ROOT}/Settings", {f"{NM}.Settings": {"Connections": dbus.Array([], signature="o"), "Hostname": "test", "CanModify": True, "VersionId": dbus.UInt64(1)}})

    @dbus.service.method(f"{NM}.Settings", out_signature="ao")
    def ListConnections(self):
        return [c.path for c in self.nm.saved]

    @dbus.service.signal(f"{NM}.Settings", signature="o")
    def NewConnection(self, path):
        pass

    @dbus.service.signal(f"{NM}.Settings", signature="o")
    def ConnectionRemoved(self, path):
        pass


class Active(Thing):
    count = 0

    def __init__(self, nm, conn, point, state):
        Active.count += 1
        self.conn, self.point = conn, point
        super().__init__(nm.bus, f"{ROOT}/ActiveConnection/{Active.count}", {f"{NM}.Connection.Active": {
            "Connection": conn.path, "SpecificObject": point.path, "Id": conn.ssid, "Uuid": conn.settings["connection"]["uuid"],
            "Type": "802-11-wireless", "Devices": dbus.Array([nm.wifi.path], signature="o"), "State": dbus.UInt32(state),
            "StateFlags": dbus.UInt32(0), "Default": state == 2, "Default6": False, "Vpn": False, "Controller": NONE, "Master": NONE}})

    @dbus.service.signal(f"{NM}.Connection.Active", signature="uu")
    def StateChanged(self, state, reason):
        pass


class Wifi(Thing):
    def __init__(self, nm):
        self.nm = nm
        super().__init__(nm.bus, f"{ROOT}/Devices/1", {
            f"{NM}.Device": {"Interface": "wlan9", "IpInterface": "wlan9", "Udi": "", "Path": "", "Driver": "", "DeviceType": dbus.UInt32(2), "HwAddress": "02:00:00:00:00:99",
                             "State": dbus.UInt32(30), "StateReason": dbus.Struct((dbus.UInt32(30), dbus.UInt32(0)), signature="uu"), "Managed": True, "Autoconnect": True, "Real": True,
                             "ActiveConnection": NONE, "AvailableConnections": dbus.Array([], signature="o"), "Capabilities": dbus.UInt32(7), "InterfaceFlags": dbus.UInt32(65539)},
            f"{NM}.Device.Wireless": {"AccessPoints": dbus.Array([], signature="o"), "ActiveAccessPoint": NONE, "Mode": dbus.UInt32(2), "Bitrate": dbus.UInt32(540000),
                                      "LastScan": dbus.Int64(1), "WirelessCapabilities": dbus.UInt32(0xFFF), "HwAddress": "02:00:00:00:00:99", "PermHwAddress": "02:00:00:00:00:99"}})

    @dbus.service.method(f"{NM}.Device")
    def Disconnect(self):
        did("leave")
        self.nm.leave()

    @dbus.service.method(f"{NM}.Device.Wireless", in_signature="a{sv}")
    def RequestScan(self, options):
        did("scan")
        GLib.timeout_add(700, lambda: self.put(f"{NM}.Device.Wireless", LastScan=dbus.Int64(self.props[f"{NM}.Device.Wireless"]["LastScan"] + 1000)))

    @dbus.service.method(f"{NM}.Device.Wireless", out_signature="ao")
    def GetAccessPoints(self):
        return [p.path for p in self.nm.points]

    @dbus.service.method(f"{NM}.Device.Wireless", out_signature="ao")
    def GetAllAccessPoints(self):
        return [p.path for p in self.nm.points]

    @dbus.service.signal(f"{NM}.Device.Wireless", signature="o")
    def AccessPointAdded(self, path):
        pass

    @dbus.service.signal(f"{NM}.Device.Wireless", signature="o")
    def AccessPointRemoved(self, path):
        pass

    @dbus.service.signal(f"{NM}.Device", signature="uuu")
    def StateChanged(self, new, old, reason):
        pass

    def state(self, new, reason=0):
        old = self.props[f"{NM}.Device"]["State"]
        self.put(f"{NM}.Device", State=dbus.UInt32(new), StateReason=dbus.Struct((dbus.UInt32(new), dbus.UInt32(reason)), signature="uu"))
        self.StateChanged(new, old, reason)


class Manager(Thing):
    def __init__(self, bus):
        self.bus, self.points, self.saved, self.active = bus, [], [], None
        super().__init__(bus, ROOT, {NM: {
            "Devices": dbus.Array([], signature="o"), "AllDevices": dbus.Array([], signature="o"), "ActiveConnections": dbus.Array([], signature="o"),
            "WirelessEnabled": True, "WirelessHardwareEnabled": True, "NetworkingEnabled": True, "Connectivity": dbus.UInt32(4), "ConnectivityCheckAvailable": True,
            "ConnectivityCheckEnabled": False, "ConnectivityCheckUri": "", "State": dbus.UInt32(70), "Version": "1.58.1", "PrimaryConnection": NONE, "Startup": False,
            "PrimaryConnectionType": "", "ActivatingConnection": NONE, "Metered": dbus.UInt32(0), "WwanEnabled": False, "WwanHardwareEnabled": False}})
        self.settings, self.wifi = Settings(self), Wifi(self)
        for n, (ssid, strength, kind) in enumerate([("Studio", 88, "psk"), ("Library", 52, "psk"), ("AT&T $Home", 61, "psk"), ("Cafe", 40, "open"), ("Office", 33, "eap")], 1):
            self.points.append(Point(bus, n, ssid, strength, kind))
        self.wifi.props[f"{NM}.Device.Wireless"]["AccessPoints"] = dbus.Array([p.path for p in self.points], signature="o")
        self.props[NM]["Devices"] = self.props[NM]["AllDevices"] = dbus.Array([self.wifi.path], signature="o")
        self.save(self.made("Studio", RIGHT))
        self.save(self.made("Library", "an-old-one"))
        self.link(self.saved[0], self.points[0], 2)
        self.wifi.props[f"{NM}.Device"]["State"] = dbus.UInt32(100)

    @staticmethod
    def made(ssid, psk):
        return {"connection": {"id": ssid, "type": "802-11-wireless"}, "802-11-wireless": {"ssid": dbus.ByteArray(ssid.encode()), "mode": "infrastructure"},
                "802-11-wireless-security": {"key-mgmt": "wpa-psk", "psk": psk}, "ipv4": {"method": "auto"}}

    def save(self, settings):
        c = Saved(self, settings)
        self.saved.append(c)
        self.listed()
        self.settings.NewConnection(c.path)
        return c

    def listed(self):
        paths = dbus.Array([c.path for c in self.saved], signature="o")
        self.settings.put(f"{NM}.Settings", Connections=paths)
        self.wifi.put(f"{NM}.Device", AvailableConnections=paths)

    def dropped(self, conn):
        if self.active and self.active.conn is conn:
            self.leave()
        self.saved.remove(conn)
        conn.Removed()
        self.settings.ConnectionRemoved(conn.path)
        self.listed()
        conn.remove_from_connection()

    def link(self, conn, point, state):
        if self.active:
            self.active.remove_from_connection()
        self.active = Active(self, conn, point, state)
        self.put(NM, ActiveConnections=dbus.Array([self.active.path], signature="o"))
        self.wifi.put(f"{NM}.Device", ActiveConnection=self.active.path)
        self.wifi.put(f"{NM}.Device.Wireless", ActiveAccessPoint=point.path if state == 2 else NONE)
        return self.active

    def leave(self):
        if self.active:
            self.active.put(f"{NM}.Connection.Active", State=dbus.UInt32(4))
            self.active.StateChanged(4, 2)
            self.active.remove_from_connection()
            self.active = None
        self.put(NM, ActiveConnections=dbus.Array([], signature="o"))
        self.wifi.put(f"{NM}.Device", ActiveConnection=NONE)
        self.wifi.put(f"{NM}.Device.Wireless", ActiveAccessPoint=NONE)
        self.wifi.state(30, 39)

    def start(self, conn, spot):
        point = next((p for p in self.points if p.path == spot), None) or next(p for p in self.points if p.ssid == conn.ssid)
        link = self.link(conn, point, 1)
        self.wifi.state(40)
        self.wifi.state(50)
        ok = point.ssid == "Cafe" or conn.psk == RIGHT
        GLib.timeout_add(500, lambda: self.end(link, point, ok))
        return link.path

    def end(self, link, point, ok):
        if self.active is not link:
            return
        if ok:
            link.put(f"{NM}.Connection.Active", State=dbus.UInt32(2))
            link.StateChanged(2, 1)
            self.wifi.put(f"{NM}.Device.Wireless", ActiveAccessPoint=point.path)
            self.wifi.state(100)
            did("joined", ssid=point.ssid)
        else:                                   # as the real one: it asks for a password, nobody answers, the link fails
            self.wifi.state(60)
            self.wifi.state(120, 7)
            link.put(f"{NM}.Connection.Active", State=dbus.UInt32(4))
            link.StateChanged(4, 3)
            did("refused", ssid=point.ssid)
            self.leave()

    @dbus.service.method(NM, out_signature="ao")
    def GetDevices(self):
        return [self.wifi.path]

    @dbus.service.method(NM, out_signature="ao")
    def GetAllDevices(self):
        return [self.wifi.path]

    @dbus.service.method(NM, out_signature="u")
    def CheckConnectivity(self):
        return 4

    @dbus.service.method(NM, in_signature="ooo", out_signature="o")
    def ActivateConnection(self, conn, device, spot):
        c = next(c for c in self.saved if c.path == conn)
        did("activate", ssid=c.ssid)
        return self.start(c, spot)

    @dbus.service.method(NM, in_signature="a{sa{sv}}oo", out_signature="oo")
    def AddAndActivateConnection(self, settings, device, spot):
        return self.add(settings, spot)

    @dbus.service.method(NM, in_signature="a{sa{sv}}ooa{sv}", out_signature="ooa{sv}")
    def AddAndActivateConnection2(self, settings, device, spot, options):
        return (*self.add(settings, spot), dbus.Dictionary({}, signature="sv"))

    def add(self, settings, spot):
        s = {str(k): dict(v) for k, v in settings.items()}
        point = next(p for p in self.points if p.path == spot)
        s.setdefault("connection", {}).setdefault("id", point.ssid)
        s.setdefault("802-11-wireless", {}).setdefault("ssid", dbus.ByteArray(point.ssid.encode()))
        c = self.save(s)
        did("add", ssid=c.ssid, psk=c.psk)
        return c.path, self.start(c, spot)

    @dbus.service.method(NM, in_signature="o")
    def DeactivateConnection(self, active):
        did("leave")
        self.leave()

    @dbus.service.signal(NM, signature="o")
    def DeviceAdded(self, path):
        pass

    @dbus.service.signal(NM, signature="o")
    def DeviceRemoved(self, path):
        pass


if __name__ == "__main__":
    if os.environ.get("DBUS_SYSTEM_BUS_ADDRESS", "") in ("", "unix:path=/run/dbus/system_bus_socket"):
        sys.exit("fakenm: only on a private bus")
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    manager = Manager(bus)
    name = dbus.service.BusName(NM, bus)
    did("ready")
    GLib.MainLoop().run()
