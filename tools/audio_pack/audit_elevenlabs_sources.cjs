/* Read-only technical audit for downloaded ElevenLabs WAV candidates.
 * Originals in Downloads are never renamed, moved, or altered. */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const downloads = 'C:\\Users\\김은준PC\\Downloads';
const output = path.join(__dirname, 'elevenlabs_sources_audit.json');
const silence = Math.pow(10, -48 / 20);
const db = (value) => Number((20 * Math.log10(Math.max(value, 1e-12))).toFixed(2));

function wavInfo(buffer) {
  if (buffer.subarray(0, 4).toString('ascii') !== 'RIFF' || buffer.subarray(8, 12).toString('ascii') !== 'WAVE') throw new Error('Not a RIFF/WAVE file');
  let pos = 12, fmt, data;
  while (pos + 8 <= buffer.length) {
    const name = buffer.subarray(pos, pos + 4).toString('ascii');
    const size = buffer.readUInt32LE(pos + 4);
    const start = pos + 8;
    if (name === 'fmt ') fmt = { format: buffer.readUInt16LE(start), channels: buffer.readUInt16LE(start + 2), sampleRate: buffer.readUInt32LE(start + 4), bits: buffer.readUInt16LE(start + 14) };
    if (name === 'data') data = { start, size };
    pos = start + size + (size & 1);
  }
  if (!fmt || !data) throw new Error('Missing fmt or data chunk');
  const bytes = fmt.bits / 8, frameBytes = bytes * fmt.channels;
  if (!Number.isInteger(bytes) || !frameBytes) throw new Error(`Unsupported ${fmt.bits}-bit encoding`);
  return { ...fmt, ...data, frames: Math.floor(data.size / frameBytes), bytes, frameBytes };
}

function sampleAt(buffer, offset, format, bits) {
  if (format === 3 && bits === 32) return buffer.readFloatLE(offset);
  if (format === 1 && bits === 8) return (buffer.readUInt8(offset) - 128) / 128;
  if (format === 1 && bits === 16) return buffer.readInt16LE(offset) / 32768;
  if (format === 1 && bits === 24) return buffer.readIntLE(offset, 3) / 8388608;
  if (format === 1 && bits === 32) return buffer.readInt32LE(offset) / 2147483648;
  throw new Error(`Unsupported WAV format ${format}/${bits}`);
}

function auditFile(file) {
  const full = path.join(downloads, file);
  const raw = fs.readFileSync(full), info = wavInfo(raw), stat = fs.statSync(full);
  let peak = 0, sumSq = 0, sum = 0, clipped = 0, first = info.frames, last = 0;
  for (let frame = 0; frame < info.frames; frame++) {
    let mono = 0;
    const base = info.start + frame * info.frameBytes;
    for (let channel = 0; channel < info.channels; channel++) mono += sampleAt(raw, base + channel * info.bytes, info.format, info.bits);
    mono /= info.channels;
    const magnitude = Math.abs(mono);
    peak = Math.max(peak, magnitude); sumSq += mono * mono; sum += mono;
    if (magnitude >= 0.999) clipped++;
    if (magnitude >= silence) { first = Math.min(first, frame); last = frame + 1; }
  }
  return {
    file, bytes: stat.size, modified_utc: stat.mtime.toISOString(), encoding: `${info.format === 3 ? 'float' : 'pcm'}-${info.bits}`,
    sample_rate: info.sampleRate, channels: info.channels, frames: info.frames, seconds: Number((info.frames / info.sampleRate).toFixed(4)),
    peak_dbfs: db(peak), rms_dbfs: db(Math.sqrt(sumSq / Math.max(info.frames, 1))), dc_offset: Number((sum / Math.max(info.frames, 1)).toFixed(7)), clipped_samples: clipped,
    leading_silence_ms: Number((first * 1000 / info.sampleRate).toFixed(2)), trailing_silence_ms: Number(((info.frames - last) * 1000 / info.sampleRate).toFixed(2)),
    sha256: crypto.createHash('sha256').update(raw).digest('hex')
  };
}

const names = fs.readdirSync(downloads).filter((name) => /^A_.*\.wav$/i.test(name)).sort((a, b) => fs.statSync(path.join(downloads, a)).mtimeMs - fs.statSync(path.join(downloads, b)).mtimeMs || a.localeCompare(b));
const files = names.map(auditFile), groups = new Map();
for (const file of files) groups.set(file.sha256, [...(groups.get(file.sha256) || []), file.file]);
const duplicate_groups = [...groups.values()].filter((group) => group.length > 1);
const report = { generated_utc: new Date().toISOString(), source_directory: downloads, filter: 'A_*.wav', silence_threshold_dbfs: -48, source_file_count: files.length, unique_audio_count: groups.size, duplicate_file_count: files.length - groups.size, duplicate_groups, files };
fs.writeFileSync(output, JSON.stringify(report, null, 2), 'utf8');
console.log(JSON.stringify({ source_file_count: report.source_file_count, unique_audio_count: report.unique_audio_count, duplicate_file_count: report.duplicate_file_count, duplicate_groups }, null, 2));
console.log(output);
