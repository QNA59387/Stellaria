"""Offline hidden-window rendering and input smoke test."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from unittest.mock import Mock,patch
import arcade
import main,prism
from engine import Game
from upgrades import choices,tier_probabilities

out=Path(__file__).resolve().parents[1]/'validation'
out.mkdir(exist_ok=True)
with patch.object(main,'Scores',return_value=Mock(load=lambda:[])),patch.object(main.MeteorWindow,'set_music'):
    w=main.MeteorWindow(False)
try:
    w.muted=True;w.start();start_x=w.game.player.x;w.keys.add(arcade.key.D);w.on_update(.1);w.keys.clear();assert w.game.player.x>start_x
    w.guide_next();assert w.guide_page==1
    for enemy in w.game.enemies:enemy.hp=0
    w.on_update(.02);assert w.game.combo==3 and len(w.game.gems)==3
    for gem in w.game.gems:gem[0],gem[1]=w.game.player.x,w.game.player.y
    for _ in range(4):w.on_update(.05)
    assert w.guide_page==1 and w.guide_ready() and len(w.game.cards)==3
    w.guide_next();assert w.guide_page==2
    assert any(card.id=='shield_4' for card in w.game.cards)
    assert all(card.effect=='shield' and card.tier<=4 for card in w.game.cards)
    w.card_age=3;w.tutorial_card(next(i for i,c in enumerate(w.game.cards) if c.id=='shield_4'))
    assert w.guide_page==2 and w.guide_ready() and len(w.game.cards)==3
    w.guide_next();assert w.guide_page==3 and w.game.player.shield==85
    w.guide_next();assert w.guide_page==4
    assert next(e for e in w.game.enemies if e.kind==4).contact_damage_override==100
    for _ in range(300):
        w.on_update(1/60)
        if w.guide_ready():break
    assert w.guide_page==4 and w.guide_ready() and w.game.combo==3 and w.game.combo_break==0
    w.guide_next();assert w.guide_page==5
    w.on_key_press(arcade.key.ESCAPE,0);assert w.state=='pause' and w.panel_tab==4
    w.on_key_press(arcade.key.ESCAPE,0);assert w.state=='briefing' and w.guide_page==5
    w.state='briefing'
    for page in range(len(main.briefing.STEPS)):
        w.guide_page=page
        if page==10:w.panel_tab=4
        w.on_draw()
        if page in (3,7,10):arcade.get_image().save(out/f'tour-{page}.png')
    g=w.game;g.level=10;g.luck_roulette=True;g.luck_multiplier=10
    g.cards=choices({},10,g.rng,10,2);g.card_probabilities=tier_probabilities({},10,10,2)
    g.card_base_probabilities=tier_probabilities({},10,1,2)
    w.state='play';w.on_update(.01);w.on_draw()
    arcade.get_image().save(out/'luck-sealed.png')
    for i in range(3):
        w.on_mouse_press(200+i*325,320,arcade.MOUSE_BUTTON_LEFT,0)
        assert len(g.cards)==3,'A reveal must not select a card'
        assert not w.cards_ready()
    w.card_age+=1.5
    assert w.cards_ready()
    w.on_draw();arcade.get_image().save(out/'luck-revealed.png')
    w.card_probability=True;w.on_draw();arcade.get_image().save(out/'luck-probability.png')
    w.card_probability=False
    w.card_action(1);assert not g.cards
    assert g.open_chest(0)
    w.card_action(0);assert g.chest_selected==0 and w.card_reveal_age(0)<0 and w.card_reveal_age(1)<0
    g.chest_reveal_timer=.7;assert w.card_reveal_age(0)>=0 and w.card_reveal_age(1)<0
    for _ in range(55):w.on_update(1/60)
    assert w.card_reveal_age(1)>=0
    assert g.cards and g.confirm_chest_card()
    assert not g.cards
    w.game=Game(9);g=w.game
    e=g.spawn(17,650,430);e.prism_age=5;prism.emit(g,e);prism.update(g,2)
    g.spawn(10,350,350);g.spawn(21,900,400)
    w.on_draw();arcade.get_image().save(out/'enemies.png')
    # Every catalog preview must render with its intentionally smaller data object.
    w.state='pause';w.panel_tab=4;g.discovered.update(range(len(main.METEORS)))
    import panels
    for index in range(len(main.METEORS)):
        w.panel_cursor=index;w.panel_scroll=w.panel_scroll_target=max(0,index-4)
        w.on_draw()
    w.performance.root=out
    status,_=w.performance.toggle(w);assert status=='started'
    for _ in range(5):w.on_update(1/60);w.on_draw()
    arcade.get_image().save(out/'performance-active.png')
    status,path=w.performance.toggle(w);assert status=='saved' and path.exists()
    import json
    report=json.loads(path.read_text(encoding='utf-8'))
    assert report['format']=='stellaria-performance-v1' and report['frames_measured']==5
    print('PASS: tutorial/cards/enemies plus F3 performance report and indicator')
finally:w.close()
