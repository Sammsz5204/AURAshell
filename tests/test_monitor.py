"""Disposable children and read-only metrics. No signals to pre-existing processes."""
import csv
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'quickshell'))
import metrics
from apps.monitor.backend import hardware, records, control
from utilities import processes


class Telemetry(unittest.TestCase):
    def test_kernel(self):
        source=hardware.Hardware()
        groups={'basic','ram','cores','gpu','sensors','storage','net','system'}
        a=source.collect(groups,metrics.temperature_sensor)
        time.sleep(.12)
        b=source.collect(groups,metrics.temperature_sensor)
        self.assertIsNone(a['cpu'])
        self.assertTrue(0<=b['cpu']<=100)
        self.assertAlmostEqual(b['ramFree']+b['ramUsed'],b['ramTotal'])
        self.assertEqual(len(b['cores']),len(b['clocks']))
        self.assertIn('gpu',b)
        self.assertTrue(any(v['path']=='/' for v in b['volumes']))
        for k in ['rx','tx','read','write']:
            if b[k] is not None:self.assertGreaterEqual(b[k],0)

    def test_absent(self):
        with tempfile.TemporaryDirectory() as d,patch.object(hardware,'SYS',Path(d)):
            s=hardware.Hardware().collect({'basic','sensors','gpu'},lambda:None)
            self.assertIsNone(s['temp'])
            self.assertIsNone(s['gpu'])
            self.assertEqual(s['sensors'],[])

    def test_demand(self):
        sampler=metrics.Sampler()
        with patch.object(metrics,'send') as send:
            sampler.request(dict(op='subscribe',rates={'processes':1,'gpu':5500}))
            self.assertEqual(sampler.rates['processes'],500)
            sampler.tick()
            self.assertTrue(send.call_args.kwargs['sample']['processes'])
            sampler.request(dict(op='subscribe',rates={}))
            self.assertIsNone(sampler.table)
            self.assertEqual(sampler.rates,{'basic':2000})

    def test_identity(self):
        table=processes.Table()
        row=dict(pid=999,birth='1',ticks=10)
        with patch.object(processes,'snapshot',side_effect=[{999:row},{999:dict(row,birth='2',ticks=50)}]),patch.object(processes,'executable',return_value=''):
            table.sample()
            self.assertIsNone(table.sample()[0]['cpu'])
        with self.assertRaises(PermissionError):
            control.perform({'pid':os.getpid(),'action':'term'})
        with self.assertRaises(PermissionError):
            control.verify(os.getpid(),processes.read(os.getpid())['birth'])

    @unittest.skipUnless(os.geteuid() and hasattr(os,'pidfd_open'),'Unprivileged Linux required')
    def test_actions(self):
        for end in ('term','kill'):
            with subprocess.Popen(['sleep','20']) as child:
                try:
                    pid=child.pid
                    row=processes.read(pid)
                    req=dict(confirmed=True,pid=pid,birth=row['birth'])
                    self.assertEqual(processes.details(pid,row['birth'])['key'],f"{pid}:{row['birth']}")
                    with self.assertRaises(ProcessLookupError):
                        control.perform(dict(req,birth='0',action='term'))
                    self.assertIsNone(child.poll())
                    control.perform(dict(req,action='nice',value=min(19,row['nice']+1)))
                    self.assertEqual(processes.read(pid)['nice'],min(19,row['nice']+1))
                    control.perform(dict(req,action='pause'))
                    self.assertTrue(os.WIFSTOPPED(os.waitpid(pid,os.WUNTRACED)[1]))
                    control.perform(dict(req,action='resume'))
                    control.perform(dict(req,action=end))
                    self.assertEqual(child.wait(timeout=3),-control.SIGNALS[end])
                    with self.assertRaises(ProcessLookupError):
                        control.perform(dict(req,action='resume'))
                finally:
                    if child.poll() is None:child.kill()

    def test_recording(self):
        with tempfile.TemporaryDirectory() as d,patch.object(records,'FOLDER',Path(d)):
            r=records.Records()
            for i in range(3):
                r.start(['cpu','gpu','cmd'],500)
                for j in range(4100):
                    r.next=0
                    r.tick({'cpu':j,'gpu':None,'cmd':'private'})
                r.finish()
            self.assertEqual(len(r.summary()),2)
            self.assertEqual(r.summary()[0]['stats'],{'cpu':[500,4099,2299.5,2299.5]})
            self.assertEqual(json.loads(Path(r.export(0,'json')).read_text())['columns'],['seconds','cpu','gpu'])
            with open(r.export(1,'csv')) as f:self.assertEqual(len(list(csv.reader(f))),3601)
            with self.assertRaises(ValueError):records.layout({'op':'importLayout','name':'../other.json'})
            records.layout({'op':'saveLayout','layout':{'name':'ok'}})
            self.assertEqual(records.layout({'op':'importLayout'})['name'],'ok')

if __name__=='__main__':unittest.main()
