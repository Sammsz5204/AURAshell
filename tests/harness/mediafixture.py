"""Local audio player on the private test bus, using paplay and MPRIS."""
from bench import verify,base
import time, subprocess,signal
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
import gi

from gi.repository import GLib
verify()
DBusGMainLoop(set_as_default=True)
subprocess.run(['ffmpeg','-loglevel','error','-i',base/'library/tone.flac','-t','32',base/'tone.wav'],check=True)
player=subprocess.Popen(['paplay','--device=aura_qa',base/'tone.wav'])
began=time.monotonic()
time.sleep(.3)
assert player.poll() is None
loop=GLib.MainLoop()
signal.signal(signal.SIGTERM,lambda *_:loop.quit())
bus=dbus.SessionBus()
name=dbus.service.BusName('org.mpris.MediaPlayer2.AuraFixture',bus)
identity='org.mpris.MediaPlayer2'
iface=identity+'.Player'
props='org.freedesktop.DBus.Properties'

class Player(dbus.service.Object):
    @dbus.service.method(props,in_signature="ss",out_signature="v")
    def Get(self,interface,key):
        return self.GetAll(interface)[key]

    @dbus.service.method(props,in_signature="s",out_signature="a{sv}")
    def GetAll(self,interface):
        if interface==identity:
            return dict(Identity='Fixture',DesktopEntry='fixture',SupportedUriSchemes=['file'],
                        SupportedMimeTypes=['audio/flac'],CanQuit=False,CanRaise=False,HasTrackList=False)
        meta={'mpris:trackid':dbus.ObjectPath('/fixture/tone'),
              'mpris:length':dbus.Int64(32000000),'xesam:title':'Frequency',
              'xesam:artist':['Studio'],'mpris:artUrl':(base/'library/cover.jpg').as_uri()}
        return dict(PlaybackStatus='Playing',Metadata=dbus.Dictionary(meta,signature="sv"),
                    Position=dbus.Int64((time.monotonic()-began)*1000000),
                    Rate=1.0,Volume=1.,MinimumRate=1.,MaximumRate=1.,
                    CanPlay=True,CanPause=False,CanControl=True,CanSeek=False,
                    CanGoNext=False,CanGoPrevious=False)
    @dbus.service.signal(props,signature="sa{sv}as")
    def PropertiesChanged(self,interface,changes,invalid):pass

service=Player(bus,'/org/mpris/MediaPlayer2')
def repeat():
    service.PropertiesChanged(iface,{'Metadata':service.GetAll(iface)['Metadata']},[])
    return True
GLib.timeout_add(1000,repeat)
try:loop.run()
finally:
    player.terminate()
    player.wait(4)
