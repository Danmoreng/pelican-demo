"""Compare WebGL captures with full-resolution Windows reference renders."""
import argparse
from pathlib import Path
import wave

from PIL import Image
import numpy as np

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('reference', type=Path, nargs='?', default=root/'dist',
                    help='Folder containing Frames/*.png and Pelican.wav')
ref = parser.parse_args().reference
images = ref/'Frames' if (ref/'Frames').is_dir() else ref
web = root / 'checks' / 'web'


def rgb(path):
    with Image.open(path) as image:
        assert image.size == (1920,1080)
        return np.asarray(image.convert('RGB'), dtype=np.int16)


def difference(left, right):
    delta = np.abs(rgb(left)-rgb(right))
    print(f'{left.name:8}  {delta.mean():.5f}   {(delta>2).mean():8.3%}  {delta.max():3}')
    return delta


print('Image       RGB MAE     >2     Max')
for second in (1,9,12,19,25,34,42,50,58,66,74,78,82):
    name = f'{second}.png'
    diff = difference(web/name, images/name)
    assert diff.mean()<2, f'Significant image difference at {second} s'

with wave.open(str(ref/'Pelican.wav')) as wav:
    assert (wav.getframerate(), wav.getnchannels(), wav.getsampwidth()) == (48000,2,2)
    original = np.frombuffer(wav.readframes(wav.getnframes()), '<i2').astype(np.float32)
rendered = np.fromfile(web/'pelican.pcm', '<i2').astype(np.float32)
assert original.size == rendered.size == 2*48000*82
noise = original - rendered
snr = 10*np.log10(np.mean(original**2)/max(1e-12,np.mean(noise**2)))
print(f'Stereo PCM: {snr:.2f} dB SNR, mean absolute error {np.abs(noise).mean():.3f}, '
      f'peak error {np.abs(noise).max():.0f} (16-bit samples)')
assert snr>30, 'Sound mismatch'
assert not difference(web/'0.png',web/'82.png').any(), 'Loop mismatch'
assert not difference(web/'0.png',web/'endpoint.png').any(), 'Unwrapped endpoint mismatch'
