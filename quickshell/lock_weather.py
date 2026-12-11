"""Fetch public weather only for a city explicitly entered in Lockscreen Studio."""
import hashlib
import json
import sys
import time
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import urlopen
from tempfile import NamedTemporaryFile
import os

def fetch(url, params):
    with urlopen(url + '?' + urlencode(params), timeout=5) as response:
        return json.load(response)

def weather(city, directory):
    directory.mkdir(parents=True, exist_ok=True)
    cache = directory / ('weather-' + hashlib.sha256(city.casefold().encode()).hexdigest()[:20])
    old = {}
    if cache.exists():
        try:
            old = json.loads(cache.read_text())
            if time.time() - cache.stat().st_mtime < 1800:
                return old
        except (OSError, ValueError):
            pass
    try:
        places = fetch('https://geocoding-api.open-meteo.com/v1/search', {'name':city,'count':1,'language':'pt'})
        place = places['results'][0]
        info = fetch('https://api.open-meteo.com/v1/forecast', {'latitude':place['latitude'],'longitude':place['longitude'],'current':'temperature_2m,weather_code,is_day','daily':'temperature_2m_max,temperature_2m_min','forecast_days':3,'timezone':'auto'})
        data = {'city':place['name'], 'temp':round(info['current']['temperature_2m']), 'code':info['current']['weather_code'], 'day':bool(info['current']['is_day']), 'hi':round(info['daily']['temperature_2m_max'][0]), 'lo':round(info['daily']['temperature_2m_min'][0]), 'next':[round(t) for t in info['daily']['temperature_2m_max'][1:3]]}
    except (OSError, KeyError, IndexError, ValueError):
        data = dict(old, stale=True)
    with NamedTemporaryFile(mode='w',dir=directory,delete=False) as tmp:
        json.dump(data,tmp)
    os.replace(tmp.name, cache)
    return data

if __name__ == '__main__':
    print(json.dumps(weather(sys.argv[1][:80], Path(sys.argv[2])) if sys.argv[1].strip() else {}))
