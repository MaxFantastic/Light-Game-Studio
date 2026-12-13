import {writeFile} from 'node:fs/promises'
const rate=24000, n=rate*12, file=Buffer.alloc(n*2+44)
file.write('RIFF');file.writeUInt32LE(n*2+36,4);file.write('WAVEfmt ',8)
file.writeUInt32LE(16,16);file.writeUInt16LE(1,20);file.writeUInt16LE(1,22)
file.writeUInt32LE(rate,24);file.writeUInt32LE(rate*2,28)
file.writeUInt16LE(2,32);file.writeUInt16LE(16,34)
file.write('data',36);file.writeUInt32LE(n*2,40)
let rumble=0,wind=0
for(let i=0;i<n;i++){
  let t=i/rate,angle=Math.PI*2*t, s=0
  for(const [j,f] of [55,82.41666667,110.16666667,164.83333333,220,261.66666667,329.66666667].entries())
    s+=Math.sin(angle*f)*(.052+.043*Math.sin(angle*(j+1)/12))/(1+j)
  const r=Math.random()-.5
  rumble=rumble*.98+r*.02;wind=wind*.55+r*.45
  s+=rumble*.48+wind*.086
  file.writeInt16LE(Math.round(s*29000),i*2+44)
}
await writeFile('assets/ambience.wav',file)
