"""Playable tutorial: controls, combo/XP, shield card, staged forced hit."""
import arcade

STEPS=[
 ('조작','WASD로 이동 · 마우스 왼쪽을 누른 채 움직이면 계속 따라갑니다.','마우스와 가까운 운석을 자동으로 조준합니다.'),
 ('콤보와 경험치','피격 없이 제한 시간 안에 적을 연속 처치하면 콤보가 쌓입니다. 기본 운석 3기를 연속으로 부수세요.','다음 적을 빠르게 처치하면 콤보가 이어지고, 피격되거나 시간이 지나면 초기화됩니다. 콤보가 높을수록 처치 점수가 증가합니다.'),
 ('쉴드 선택','카드 3장 중 하나를 선택하세요.','쉴드는 체력보다 먼저 피해를 흡수하고, 기본 초당 0.5씩 재충전됩니다.'),
 ('콤보와 쉴드 확인','현재 COMBO 3과 HEALTH / SHIELD 수치를 확인하세요.','콤보는 피격 없이 빠르게 연속 처치할 때 쌓이는 점수 배율이며, 쉴드는 체력보다 먼저 소모됩니다.'),
 ('돌진 피격','이동이 잠긴 상태입니다. 위에서 접근하는 돌진체의 공격을 확인하세요.','쉴드가 공격 전체를 막으면 콤보가 유지됩니다. 체력이 직접 피해를 받으면 콤보가 끊깁니다.'),
 ('필요할 때 확인','ESC에서 현재 능력치와 카드·운석 도감을 확인할 수 있습니다.','본게임 시작 시 튜토리얼의 점수·강화·체력·쉴드는 모두 초기화됩니다.')
]

# 튜토리얼 버튼 위치: (x, y, 너비, 높이). 안내 문구 아래 오른쪽에 작게 배치.
NEXT=(1000,48,200,40)
PREV=(840,48,150,40)

def hit(x,y):
    for name,(bx,by,bw,bh) in (('next',NEXT),('prev',PREV)):
        if bx<=x<=bx+bw and by<=y<=by+bh:return name
    return None

def draw(window,text,box):
    page=window.guide_page;window.draw_game()
    cyan=(72,230,231);white=(238,246,255);muted=(157,181,204);targets=[]
    if page==0:
        p=window.game.player;targets=[(p.x-65,p.y-65,130,130)]
    elif page==1:
        if window.game.gems:targets=[(g[0]-18,g[1]-18,36,36) for g in window.game.gems]
        elif window.game.enemies:targets=[(e.x-e.r-7,e.y-e.r-7,e.r*2+14,e.r*2+14) for e in window.game.enemies]
    elif page==2:targets=[(145,210,990,265)]
    elif page in (3,5):
        # Exact bounds of the two-line HEALTH / SHIELD HUD.
        targets=[(8,642,330,70)]
    elif page==4:
        p=window.game.player;targets=[(p.x-70,p.y-70,140,140)]
    else:targets=[]
    for x,y,w,h in targets:
        left=max(12,min(1268,x));bottom=max(210,min(708,y))
        right=max(left+4,min(1268,x+w));top=max(bottom+4,min(708,y+h))
        arcade.draw_lbwh_rectangle_outline(left,bottom,right-left,top-bottom,cyan,3)
    box(70,35,1140,164,(5,15,29,248));title,line1,line2=STEPS[page]
    text(f'{page+1} / {len(STEPS)}',110,172,12,cyan)
    text(title,215,168,21,white,bold=True);text(line1,110,132,15,white);text(line2,110,103,14,muted)
    ready=window.guide_ready()
    if page==1:
        arcade.draw_polygon_filled([(93,88),(100,78),(93,68),(86,78)],(190,205,220))
        text('오브 3개 획득 완료 · 다음으로 가기를 눌러 카드 선택',115,70,12,(100,245,220) if ready else (190,205,220))
        text('튜토리얼 진행 중',1190,172,13,cyan,anchor_x='right')
    elif page in (2,4):text('튜토리얼 진행 중',1190,172,13,cyan,anchor_x='right')
    if page==0: label='시작 / ENTER'
    elif page==3: label='확인 / ENTER'
    elif page==5: label='본게임 시작 / ENTER'
    else: label='다음으로 / ENTER'
    window.button(label,NEXT[0],NEXT[1],NEXT[2],ready,13,NEXT[3])
    if page==0: prev_label='메인화면으로' if window.guide_from_menu else '돌아가기'
    else: prev_label='이전으로'
    window.button(prev_label,PREV[0],PREV[1],PREV[2],True,13,PREV[3])
