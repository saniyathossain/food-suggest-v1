// Speaks every line of script.json with one voice, into voice/<id>.wav. Needs `npm i --no-save kokoro-js` and, on the first run, its
// model from huggingface.co (326 MB). node tools/speak.mjs [voice] [speed]
import { readFileSync, mkdirSync } from 'node:fs';
import { KokoroTTS } from 'kokoro-js';
const [voice = 'af_heart', speed = '0.96'] = process.argv.slice(2);
// how Pathya, suhoor and iftar are said: the voice guesses them wrong
const said = [['pˈæθɪə', 'pˈɔtʰoʊ'], ['sˈuːhoːɹ', 'suhˈʊɹ'], ['sˈuːhoɹ', 'suhˈʊɹ'], ['ˈɪftɚ', 'ˈɪftɑːɹ']];
const tts = await KokoroTTS.from_pretrained('onnx-community/Kokoro-82M-v1.0-ONNX', { dtype: 'fp32', device: 'cpu' });
const tokenizer = tts.tokenizer;
tts.tokenizer = (sounds, options) => {
  for (const [from, to] of said) sounds = sounds.replaceAll(from, to);
  console.log(' ', sounds);
  return tokenizer(sounds, options);
};
mkdirSync('voice', { recursive: true });
let total = 0;
for (const { id, phrases } of JSON.parse(readFileSync('script.json', 'utf8'))) {
  const audio = await tts.generate(phrases.join(' '), { voice, speed: Number(speed) });
  await audio.save(`voice/${id}.wav`);
  const seconds = audio.audio.length / audio.sampling_rate; total += seconds;
  console.log(id, seconds.toFixed(2));
}
console.log('total', total.toFixed(2));
