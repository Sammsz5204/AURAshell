"""No elevated helper. Only a confirmed single target may be changed."""
import os
import signal
from pathlib import Path
from utilities.processes import executable, read

SIGNALS = {'term':signal.SIGTERM,'kill':signal.SIGKILL,'pause':signal.SIGSTOP,'resume':signal.SIGCONT}
PROTECTED = set(('init systemd systemd-logind dbus-daemon dbus-broker dbus-broker-launch '
                 'quickshell qs hyprland hyprlock hypridle hyprpaper hyprpolkitagent '
                 'wireplumber pipewire pipewire-pulse pulseaudio xwayland login sddm '
                 'hyprsunset hyprlauncher uwsm gpg-agent rtkit-daemon pipewire-media-session '
                 'mpd swww-daemon awww-daemon kwalletd6 at-spi-bus-launcher '
                 'wayland-session ssh-agent gnome-keyring-daemon polkitd').split())


def verify(pid, birth):
    if os.geteuid()==0 or os.getuid()!=os.geteuid() or pid<=1:
        raise PermissionError('Operação não autorizada')
    row = read(pid)
    if row['birth'] != birth:
        raise ProcessLookupError('Identidade do processo alterada')
    path = Path('/proc')/str(pid)
    exe = executable(pid)
    command = (path/'cmdline').read_bytes().lower()
    names = {os.path.basename(exe).casefold(),row['name'].casefold()}
    if (not exe or names & PROTECTED or any(n.startswith(('xdg-','systemd-','hyprland','dbus-','polkit-')) for n in names)
            or b'/quickshell/' in command or b'/aurashell/' in command):
        raise PermissionError('Processo protegido da sessão')
    # Protect the sampling bridge, shell and parents even if renamed.
    parent = os.getpid()
    while parent>1:
        if parent==pid:
            raise PermissionError('Processo essencial da sessão')
        try:
            parent = read(parent)['parent']
        except OSError:
            break
    status = (path/'status').read_text()
    owners = next(line for line in status.splitlines() if line.startswith('Uid:')).split()[1:]
    if set(owners)!={str(os.getuid())}:
        raise PermissionError('Proprietário incompatível')
    return row


def perform(request):
    if request.get('confirmed') is not True:
        raise PermissionError('Confirmação necessária')
    pid, birth, action = int(request['pid']), request['birth'], request['action']
    if action not in SIGNALS and action!='nice':
        raise ValueError('Ação inválida')
    if pid<=1 or not hasattr(os,'pidfd_open') or not hasattr(signal,'pidfd_send_signal'):
        raise PermissionError('Identidade não verificável')
    fd = os.pidfd_open(pid)
    try:
        verify(pid,birth)
        if action=='nice':
            value=int(request['value'])
            if not -20<=value<=19:
                raise ValueError('Prioridade inválida')
            # Linux setpriority is PID-based. Check liveness and identity again.
            signal.pidfd_send_signal(fd,0)
            if read(pid)['birth'] != birth:
                raise ProcessLookupError('Identidade alterada')
            os.setpriority(os.PRIO_PROCESS,pid,value)
        else:
            signal.pidfd_send_signal(fd,SIGNALS[action])
    finally:
        os.close(fd)
