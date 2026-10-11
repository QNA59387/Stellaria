# 자산 이관 목록

정확한 경로·크기·SHA-256 목록: reference/source_manifest.json.
원본 자산 88 PNG에는 실제 런타임 자산과 과거 컨셉 그림이 섞여 있습니다.

- assets/ui/chests/: 8등급 개별 PNG. 추후 동일 기준 시각 크기로 표시,
  이미지 전체 크기와 불투명 상자 본체 크기를 구분해 잘림/스프라이트 오염 검사.
- assets/ui/badges/: 12종 × 6단계 = 72개 PNG.
  red_diamond 파일명은 현재 사용자 용어 '스페셜'에 대응. 획득 번호는 동적으로 표시.
- assets/stellaria-menu-logo.png: 현재 main.py가 실제 로드하는 메뉴 로고.
  새 프로젝트 assets/ui에 그대로 복사. 확대·축소/광원 애니메이션 없음.
- stellaria-cover, cover-alpha, cosmic_treasure_chest, assets/concepts/: 참고 자산.
  현재 실행에 무조건 포함하지 않음.
- *.wav: 배경 음악, 보스 경보/레이저, 일반 레이저, 사격/피격/쉴드 효과.
  원본 파일명 보존. 현재는 reference 안에만 있고 재생하지 않음.
- BMHANNAPro.ttf: 미리보기 한글 폰트. 다른 원본 TTF는 reference 보존.
  폰트/외부 오디오의 배포 사용 조건은 최종 실행본 배포 전 원 제공 조건 확인.
- space.frag, visuals.py, render_cache.py, effect_batch.py: 도형/셰이더/런타임 효과 원본.
  Godot shader/CanvasItem으로 이관 필요. 화면 캡처를 게임 스프라이트로 사용하지 않음.

reference는 .gdignore로 Godot 가져오기에서 제외했습니다.
각 기능 이관 시 필요한 자산만 assets 아래 복사하여 첫 실행의 불필요한 가져오기를 줄입니다.
