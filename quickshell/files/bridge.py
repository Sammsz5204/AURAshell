"""File clipboard offers and opt-in local D-Bus integration."""
from pathlib import Path
import os
import select
import subprocess as sp
import sys
import tempfile
from gi.repository import Gio, GLib
from catalog import local

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'utilities'))
from capture import native, runtime

def offer(paths,cut):
    data='\r\n'.join(Path(path).as_uri() for path in paths)+'\r\n'
    with tempfile.NamedTemporaryFile(dir=runtime()) as f:
        f.write(data.encode())
        f.flush()
        p=sp.Popen([native(),'files','cut' if cut else 'copy',f.name],stdin=sp.DEVNULL,stdout=sp.PIPE,
                   stderr=sp.DEVNULL,start_new_session=True)
        if not select.select([p.stdout],[],[],5)[0] or p.stdout.readline()!=b'ready\n':
            p.terminate()
            raise ValueError('Não foi possível copiar a seleção')
        p.stdout.close()
        return p


def paste(dest):
    data=sp.check_output([native(),'read-files'],timeout=4).decode().splitlines()
    paths=[local(v) for v in data if v.startswith('file:')]
    if not paths:
        raise ValueError('Não há arquivos locais na área de transferência')
    return dict(kind='move' if data[0]=='cut' else 'copy',paths=paths,dest=dest)


BUS='org.freedesktop.FileManager1'
OBJECT='/org/freedesktop/FileManager1'
XML='<node><interface name="'+BUS+'">'+''.join(
    '<method name="'+name+'"><arg type="as" direction="in"/><arg type="s" direction="in"/></method>'
    for name in ['ShowFolders','ShowItems','ShowItemProperties'])+'</interface></node>'


class Registration:
    def __init__(self,send):
        self.send=send
        self.owner=0
        self.registration=0
        self.connection=None

    def call(self,conn,sender,path,iface,method,args,invocation):
        try:
            paths=[local(s) for s in args.unpack()[0] if s.startswith('file:')]
            if not paths:raise ValueError('URI local necessária')
            self.send('external',method=method,paths=paths)
            invocation.return_value(GLib.Variant('()',()))
        except Exception as e:
            invocation.return_dbus_error('org.freedesktop.DBus.Error.InvalidArgs',str(e))

    def enable(self,value):
        if value and not self.owner:
            def acquired(conn,name):
                self.connection=conn
                spec=Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0]
                self.registration=conn.register_object(OBJECT,spec,self.call,None,None)
                self.send('bus',status='Ativo')
            def lost(*args):
                self.send('bus',status='Nome indisponível ou já em uso')
            self.owner=Gio.bus_own_name(Gio.BusType.SESSION,BUS,Gio.BusNameOwnerFlags.DO_NOT_QUEUE,None,acquired,lost)
        if not value and self.owner:
            Gio.bus_unown_name(self.owner)
            if self.connection and self.registration:
                self.connection.unregister_object(self.registration)
            self.owner=self.registration=0
            self.send('bus',status='Desativado')
