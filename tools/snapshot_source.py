"""Read-only Arcade inventory/export. Run with python -B; never imports the game."""
import argparse
import dataclasses
import hashlib
import importlib.util
import json
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    args = parser.parse_args()
    source = args.source.resolve()
    destination = ROOT / 'reference' / 'arcade'
    if destination.exists():
        raise SystemExit('Snapshot already exists; preserve it and review source changes explicitly.')
    destination.mkdir(parents=True)
    manifest = []
    # Deliberately omit scores, settings, credentials, caches, runtime and user records.
    paths = sorted(set(source.glob('*.py')) | set(source.glob('*.pyx')) |
                   set(source.glob('*.frag')) | set(source.glob('*.wav')) |
                   set(source.glob('*.ttf')) | set(source.glob('*.md')) |
                   set((source / 'assets').rglob('*.png')) |
                   set((source / 'tests').glob('*.py')) |
                   {source / 'requirements.txt', source / 'VERSION.txt'})
    for path in paths:
        if not path.is_file():
            continue
        relative = path.relative_to(source)
        before = hashlib.sha256(path.read_bytes()).hexdigest()
        target = destination / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, target)
        assert hashlib.sha256(target.read_bytes()).hexdigest() == before
        manifest.append(dict(path=relative.as_posix(), bytes=path.stat().st_size, sha256=before))
    modules = {}
    for name in ('config', 'upgrades', 'badges'):
        spec = importlib.util.spec_from_file_location(name, destination / (name + '.py'))
        module = importlib.util.module_from_spec(spec)
        sys.modules[name] = module
        spec.loader.exec_module(module)
        modules[name] = module
    config, upgrades, badges = (modules[x] for x in ('config', 'upgrades', 'badges'))
    catalog = {
        'schema_version': 1,
        'origin': 'Read-only Arcade snapshot; data only, no Godot gameplay implemented',
        'resolution': [config.WIDTH, config.HEIGHT],
        'rarities': config.RARITIES, 'rarity_colors_rgb': config.COLORS,
        'base_card_weights': config.WEIGHTS,
        'meteors': [dict(id=i, name=r[0], hp=r[1], speed=r[2], radius=r[3],
                         score=r[4], first_spawn_seconds=r[5],
                         color_rgb=config.meteor_color(i)) for i, r in enumerate(config.METEORS)],
        'upgrades': [dataclasses.asdict(x) for x in upgrades.UPGRADES],
        'badges': [dataclasses.asdict(x) for x in badges.BADGES],
        'badge_tier_names': badges.TIER_NAMES, 'badge_tier_colors_rgb': badges.TIER_COLORS,
    }
    (ROOT / 'data').mkdir(exist_ok=True)
    (ROOT / 'data' / 'source_catalog.json').write_text(json.dumps(catalog, ensure_ascii=False, indent=2), encoding='utf-8')
    (ROOT / 'reference' / 'source_manifest.json').write_text(json.dumps({'source': str(source), 'files': manifest}, ensure_ascii=False, indent=2), encoding='utf-8')
    for relative, target_relative in (
        ('assets/stellaria-menu-logo.png', 'assets/ui/stellaria-menu-logo.png'),
        ('BMHANNAPro.ttf', 'assets/fonts/BMHANNAPro.ttf'),
    ):
        target = ROOT / target_relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(destination / relative, target)
    for entry in manifest:
        assert hashlib.sha256((source / entry['path']).read_bytes()).hexdigest() == entry['sha256']
    print(json.dumps({'snapshot_files': len(manifest), 'meteors': len(catalog['meteors']),
                      'cards': len(catalog['upgrades']), 'badges': len(catalog['badges']),
                      'original_files_unchanged': True}, ensure_ascii=False))

if __name__ == '__main__':
    main()
