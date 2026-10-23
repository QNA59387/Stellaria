# Per-ship starting upgrades (2026-10-23, user design via GPT)

Implemented by Claude Opus 5.5. Data: `scripts/core/start_upgrades.gd` (all numbers). Picker: `scripts/ui/start_upgrade_picker.gd`
(opened by 출격 in `ship_select.gd`; click, or 1/2/3 then Enter; Esc back; hover never picks). The choice lives in `App.start_upgrade`
(never saved, cleared when the ship screen opens) and `RunState.start_upgrade` (this run only). Tests: `tests/start_upgrades_test.gd` 60/0.

Interpretations to confirm with the user:
- 가속 항행 "대쉬 이동 거리 1칸 증가": dash distance x4/3 (one more third of a dash), not one more stamina cell.
- 전방위 화염 "피해 감소 없음": each enemy the ring passes takes half a full cone volley (a cone usually lands about half its tongues).
- 플레어 "연속 분사": the cone fires 1.1 volleys a second (the kit's rate); not a per-frame stream.
- 비상 요새 reuses the fortress visuals; 폭풍 회수 shows "궁극기 +N%" over the ship.

Balance observations asked for (not measured with players yet; to collect in play): focus uptime, Orion focus DPS, flare 360 clear speed and
readability, chain-blast overlaps, green-beam crit ceiling, titan boss ram DPS, shield kept by 전투 충전, time to 100 combo, how often
무한 관통 caps, rift casts per minute. Human verification of feel and visuals is pending (NOT VERIFIED).
