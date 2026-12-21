"""Usage: python tests/score.py source.m4a. Reimport score/ in Godot afterwards."""
import sys, subprocess
from pathlib import Path
source=Path(sys.argv[1]).resolve(strict=True)
out=Path(__file__).resolve().parents[1]/'score'
out.mkdir(exist_ok=True)
# Preserve the initial attack. Overlap the head on the last 1.2 s and jump past
# that overlap on subsequent loops (sound.gd sets loop_offset).
for i,(start,end) in enumerate([(0,99),(100,210),(210,None)],1):
    trim='atrim=start='+str(start)+('' if end is None else ':end='+str(end))
    graph=(f'[0:a:0]{trim},asetpts=PTS-STARTPTS,asplit=2[full][copy];'
           '[copy]atrim=duration=1.2,asetpts=PTS-STARTPTS[head];'
           '[full][head]acrossfade=d=1.2:c1=qsin:c2=qsin,volume=-3dB[out]')
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(source),'-filter_complex',graph,
                    '-map','[out]','-map_metadata','-1','-c:a','libvorbis','-q:a','6',
                    str(out/('phase%d.ogg'%i))],check=True)

