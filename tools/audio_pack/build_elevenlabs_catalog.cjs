/* Builds a non-destructive review catalog from the technical audit.
 * Cue assignment follows the known ElevenLabs download batch order. */
const fs = require('fs');
const path = require('path');

const root = __dirname;
const audit = require('./elevenlabs_sources_audit.json');
const cues = [
  'card_transform', 'card_failure', 'ui_interaction', 'projectile_curve', 'energy_wave', 'laser_fire',
  'blackhole_loop', 'blackhole_collapse', 'gravity_absorb', 'infected_death', 'infected_emerge', 'infected_rift_form',
  'crystal_break', 'shield_break', 'shield_crack', 'teleport', 'cutter_dash', 'enemy_dash', 'boss_destruction',
  'explosion_large', 'explosion_small', 'shield_hit', 'hit_heavy', 'hit_light', 'energy_charge', 'warning_lethal',
  'warning_general', 'player_shot_rapid', 'player_shot_heavy', 'player_shot_light'
];

function variant(name) { const hit = name.match(/#(\d)-/); return hit ? Number(hit[1]) : 0; }
function score(file) {
  // Technical readiness only, deliberately not an aesthetic-quality judgement.
  const onset = Math.max(0, 1 - file.leading_silence_ms / 350);
  const tail = Math.max(0, 1 - Math.max(0, file.trailing_silence_ms - 1800) / 1800);
  const headroom = Math.max(0, Math.min(1, (-file.peak_dbfs - 1) / 12));
  const clean = file.clipped_samples === 0 ? 1 : 0;
  return Number((onset * .42 + tail * .23 + headroom * .20 + clean * .15).toFixed(3));
}

const blocks = [];
let current = [];
for (const file of audit.files) {
  // The first prompt's #1 was downloaded repeatedly.  It is still one block.
  const repeatedFirstVariant = current.length && current.every((item) => item.sha256 === file.sha256);
  if (variant(file.file) === 1 && current.length && !repeatedFirstVariant) { blocks.push(current); current = []; }
  current.push(file);
}
if (current.length) blocks.push(current);
if (blocks.length !== cues.length) throw new Error(`Expected ${cues.length} prompt blocks; found ${blocks.length}`);

const catalog = blocks.map((files, index) => {
  const unique = [...new Map(files.map((file) => [file.sha256, file])).values()]
    .map((file) => ({ ...file, technical_readiness: score(file) }))
    .sort((a, b) => b.technical_readiness - a.technical_readiness || a.file.localeCompare(b.file));
  return {
    id: cues[index],
    source_order: index + 1,
    inferred_assignment: true,
    review_note: 'Technical ordering only. Confirm sound character by listening before game integration.',
    recommended_for_listening_first: unique[0].file,
    candidates: unique
  };
});

const output = {
  generated_utc: new Date().toISOString(),
  source_directory: audit.source_directory,
  source_file_count: audit.source_file_count,
  unique_audio_count: audit.unique_audio_count,
  duplicate_file_count: audit.duplicate_file_count,
  cue_count: catalog.length,
  catalog
};
fs.writeFileSync(path.join(root, 'elevenlabs_sources_catalog.json'), JSON.stringify(output, null, 2), 'utf8');
const markdown = [
  '# ElevenLabs SFX source review catalog', '',
  `- Originals: \`${audit.source_directory}\` (untouched)`,
  `- Candidates: ${audit.source_file_count} files / ${audit.unique_audio_count} unique sounds`,
  `- Duplicate downloads: ${audit.duplicate_file_count} (retained)`,
  '- “Listen first” is a technical-readiness recommendation, not a creative approval.', '',
  '| Cue | Listen first | Duration | RMS | Leading / trailing silence |',
  '| --- | --- | ---: | ---: | ---: |'
];
for (const group of catalog) {
  const best = group.candidates[0];
  markdown.push(`| ${group.id} | ${best.file} | ${best.seconds}s | ${best.rms_dbfs} dBFS | ${best.leading_silence_ms} / ${best.trailing_silence_ms} ms |`);
}
fs.writeFileSync(path.join(root, 'elevenlabs_sources_catalog.md'), markdown.join('\n') + '\n', 'utf8');
console.log(JSON.stringify({ cue_count: catalog.length, candidates: audit.unique_audio_count, output: 'elevenlabs_sources_catalog.json' }, null, 2));
