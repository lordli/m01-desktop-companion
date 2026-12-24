"""The two lines Akane says in the film, spoken by the app's own voice helper. Needs the voice from README."""
import json,struct,subprocess,sys
from pathlib import Path
T=Path(sys.argv[1])
python=Path.home()/'Library/Application Support/M-01/voice/env/bin/python'
helper=subprocess.Popen([python,'-I','akane_voice.py'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
for i,(language,text) in enumerate([('Chinese','你終於想起我了？我才沒有在等你。'),('Japanese','やっと思い出したの？別に待ってなんかいないわよ。')]):
    helper.stdin.write((json.dumps({'id':i+1,'text':text,'language':language})+'\n').encode());helper.stdin.flush()
    size=struct.unpack('<II',helper.stdout.read(8))[1]
    assert size,text
    (T/f'voice{i}.wav').write_bytes(helper.stdout.read(size))
helper.stdin.close()
helper.wait()
