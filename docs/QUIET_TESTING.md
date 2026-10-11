# 사용자 작업을 방해하지 않는 테스트

사용자 요청: Godot 테스트 시작/종료 때 발로란트 화면에서 포커스가 빠지지 않도록 하고 테스트 소리를 내지 않는다.

- 자동 로직/회귀 검사는 tests/Run-QuietTest.ps1로 실행한다. --headless --audio-driver Dummy 및 CreateNoWindow=true를 사용한다. 게임 창과 별도 콘솔 창을 만들지 않으며 실제 오디오 장치로 출력하지 않는다.
- 편집기 Play/Stop, Funplay enter_play_mode/exit_play_mode로 시각 테스트를 자동 실행하지 않는다. 창 활성화나 종료 후 편집기 재활성화를 방지하기 위한 운영 방침이다.
- 실제 렌더링/입력/소리 검증은 headless 검사로 완료 처리하지 않는다. 화면을 띄워야 한다면 먼저 사용자에게 허락을 구하고, 허락 전에는 그 검증을 보류했다고 명시한다. 소리 검증 역시 별도 허락이 필요하다.
- 일반 플레이의 project.godot 오디오 설정, 시스템 음량, 발로란트 설정은 변경하지 않는다.
- 각 테스트는 고유 로그를 사용하고 자신이 시작한 프로세스만 관리한다. Godot 편집기를 종료하거나 다른 프로세스의 포커스를 변경하지 않는다.

실행 예: rtk proxy powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-QuietTest.ps1 -TestScript boss_attack_patterns_test.gd

Windows의 기본 스크립트 실행 제한 때문에 위 옵션은 이 PowerShell 프로세스에만 적용한다. 사용자/시스템 실행 정책은 변경하지 않는다. 이 저장소에서 확인한 테스트 실행기에만 사용한다.

Godot4.6.3 로컬 --help에서 --headless가 headless 디스플레이와 Dummy 오디오를 사용함을 확인했다. 이 방식은 실제 시각 검사를 대체하지 않으며, 발로란트와의 동시 실행 중 포커스 유지 여부는 사용자 화면에서 별도로 확인하지 않았다.
