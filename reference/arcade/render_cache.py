"""Reusable GPU sprites for light effects and one-time nebula baking."""
import math
from collections import OrderedDict
import arcade
from PIL import Image, ImageDraw
from pyglet.graphics import Batch
from pyglet.math import Mat4


def render_texture(image):
    # Simulation owns collision circles/segments; render sprites need no alpha scan.
    return arcade.Texture(image,hit_box_points=((-1,-1),(1,-1),(1,1),(-1,1)))

class WorldTextBatch:
    def __init__(self):
        self.batch=Batch();self.labels=OrderedDict();self.used={};self.active=set();self.previous=set()

    def emit(self,value,x,y,size,color,**kwargs):
        window=arcade.get_window();rw,rh=window.render_size
        sx,sy=rw/1280,rh/720
        font=kwargs.pop('font_name')
        style=(str(value),size*sy,font,tuple(sorted(kwargs.items())))
        index=self.used.get(style,0);self.used[style]=index+1
        key=(style,index);self.active.add(key)
        if key not in self.labels:
            self.labels[key]=arcade.Text(str(value),x*sx,y*sy,color,size*sy,font_name=font,batch=self.batch,**kwargs)
        label=self.labels[key];self.labels.move_to_end(key)
        for name,new in (('x',x*sx),('y',y*sy),('color',color)):
            if getattr(label,name)!=new:setattr(label,name,new)
        if not label.visible:label.visible=True

    def flush(self):
        for key in self.previous-self.active:
            if key in self.labels:self.labels[key].visible=False
        self.previous=self.active.copy()
        if self.used:
            window=arcade.get_window();ctx=window.ctx;old=ctx.projection_matrix
            rw,rh=window.render_size
            try:
                ctx.projection_matrix=Mat4.orthogonal_projection(0,rw,0,rh,-100,100)
                self.batch.draw()
            finally:ctx.projection_matrix=old
        self.used.clear();self.active.clear()
        while len(self.labels)>1024:
            _,label=self.labels.popitem(last=False);label.label.delete()


class LightBatch:
    def __init__(self,stream=True):
        from effect_batch import EffectBatch
        self.stream=EffectBatch(arcade.get_window().ctx) if stream else None
        self.sprites=arcade.SpriteList()
        self.pool=[]
        self.used=0
        self.previous_used=0
        self.textures={}
        self.bodies=OrderedDict()
        self.textures['pixel']=render_texture(Image.new('RGBA',(2,2),(255,255,255,255)))
        for kind in ('flame','burst','ice','disc'):
            im=Image.new('RGBA',(192,192));draw=ImageDraw.Draw(im)
            if kind=='flame':
                draw.ellipse((14,14,178,178),fill=(255,255,255,18))
                draw.polygon([(25,130),(40,65),(68,90),(83,20),(108,85),(138,51),(155,130),(119,160),(60,160)],fill=(255,255,255,110))
                draw.polygon([(57,132),(81,82),(101,110),(119,94),(133,137),(99,155)],fill=(255,255,255,215))
            elif kind=='burst':
                draw.ellipse((20,20,172,172),outline=(255,255,255,175),width=3)
                for j in range(12):
                    a=j*math.tau/12;r=47+(j%3)*9
                    draw.line((96+math.cos(a)*r,96+math.sin(a)*r,96+math.cos(a)*90,96+math.sin(a)*90),fill=(255,255,255,210),width=3)
            else:
                draw.ellipse((4,4,188,188),fill=(255,255,255,24),outline=(255,255,255,160),width=2)
                if kind=='ice':
                    for j in range(18):
                        a=j*math.tau/18;r=24+j%5*9
                        draw.line((96+math.cos(a)*r,96+math.sin(a)*r,96+math.cos(a)*(r+19),96+math.sin(a)*(r+19)),fill=(255,255,255,170),width=2)
            self.textures[kind]=render_texture(im)
        for tier in range(7):
            im=Image.new('RGBA',(48,48));draw=ImageDraw.Draw(im)
            draw.ellipse((1,1,47,47),fill=(255,255,255,20))
            draw.polygon([(24,10),(33,24),(24,38),(15,24)],fill=(255,255,255,255))
            if tier>=3:draw.line([(24,5),(38,24),(24,43),(10,24),(24,5)],fill=(255,255,255,130),width=1)
            self.textures[('gem',tier)]=render_texture(im)
        for kind in ('glow','beam'):
            im=Image.new('RGBA',(128,128))
            draw=ImageDraw.Draw(im)
            if kind=='glow':
                for radius,alpha in ((63,12),(43,26),(28,65),(8,255)):
                    draw.ellipse((64-radius,64-radius,64+radius,64+radius),fill=(255,255,255,alpha))
            else:
                for half,alpha in ((62,18),(31,55),(15,230),(5,255)):
                    draw.rectangle((0,64-half,127,64+half),fill=(255,255,255,alpha))
            self.textures[kind]=render_texture(im)

    def emit(self,kind,x,y,width,height,color,angle=0):
        if self.stream is not None:
            self.stream.emit(kind,self.textures[kind],x,y,width,height,color,angle)
            return
        if self.used==len(self.pool):
            sprite=arcade.Sprite(self.textures[kind])
            self.pool.append(sprite);self.sprites.append(sprite)
        sprite=self.pool[self.used];self.used+=1
        sprite.texture=self.textures[kind]
        sprite.position=(x,y);sprite.size=(max(.1,width),max(.1,height))
        sprite.angle=angle;sprite.color=color[:3];sprite.alpha=color[3] if len(color)>3 else 255
        if not sprite.visible:sprite.visible=True

    def ring(self,x,y,r,color,width):
        # Quantize only texture stroke ratios; world radius stays exact.
        ratio=max(1,min(24,round(width/max(1,r)*64)))
        key=('ring',ratio)
        if key not in self.textures:
            im=Image.new('RGBA',(256,256));draw=ImageDraw.Draw(im)
            for factor,alpha in ((4,14),(2,40),(1,210)):
                stroke=max(1,ratio*factor)
                draw.ellipse((18,18,238,238),outline=(255,255,255,alpha),width=stroke)
            self.textures[key]=render_texture(im)
        self.emit(key,x,y,r*256/110,r*256/110,color)

    def body_key(self,e,craters):
        if not craters:return ('body',e.kind)
        key=getattr(e,'render_key',None)
        if key is None:
            key=('body',e.kind,e.outline,e.uid);e.render_key=key
        return key

    def body(self,e,points,angle,color,craters,targeted=False):
        # One image per silhouette, not per size or animation frame.
        key=self.body_key(e,craters)
        if key not in self.bodies:
            im=Image.new('RGBA',(192,192));draw=ImageDraw.Draw(im)
            ca,sa=math.cos(angle),math.sin(angle)
            local=[]
            for x,y in points:
                dx,dy=(x-e.x)/e.r,(y-e.y)/e.r
                local.append((96+(dx*ca+dy*sa)*78,96-(-dx*sa+dy*ca)*78))
            draw.polygon(local,fill=(53,38,63,255))
            outline=tuple(color[:3])+(245,)
            # A single identity rim: every meteor uses the same accent as its
            # core, attack telegraph and special effect.
            draw.line(local+[local[0]],fill=outline,width=7)
            if craters:
                for i in range(3):
                    a=i*2.1+e.uid;x=96+math.cos(a)*31.2;y=96-math.sin(a)*31.2;r=(.11+i*.025)*78
                    draw.ellipse((x-r,y-r,x+r,y+r),fill=(29,20,37,255))
                    draw.line((96,96,x,y),fill=(111,62,137,75),width=2)
            normal=render_texture(im)
            hit=Image.new('RGBA',im.size,(245,245,245,255));hit.putalpha(im.getchannel('A'))
            target=im.copy();target_draw=ImageDraw.Draw(target)
            # Targeting replaces that one rim instead of adding another ring.
            target_draw.line(local+[local[0]],fill=(72,230,231,255),width=11)
            self.bodies[key]=(normal,render_texture(hit),render_texture(target))
        self.bodies.move_to_end(key)
        normal,hit,target=self.bodies[key]
        self.textures['_body']=hit if e.hit_flash>0 else (target if targeted else normal)
        self.emit('_body',e.x,e.y,e.r*192/78,e.r*192/78,(255,255,255),-math.degrees(angle))
        # Reclaim old run / dead enemy textures, keeping memory bounded.
        while len(self.bodies)>320:
            # Arcade's atlas releases images after the final texture reference dies.
            self.bodies.popitem(last=False)

    def flush(self):
        if self.stream is not None:
            self.stream.flush();return
        for i in range(self.used,self.previous_used):self.pool[i].visible=False
        self.previous_used=self.used
        if self.used:self.sprites.draw()
        self.used=0


def create_space(ctx,quad,source,width,height):
    vertex='#version 330\nin vec2 in_vert; void main(){gl_Position=vec4(in_vert,0.,1.);}'
    split=source.index(' for(int i=0;i<3;i++)')
    nebula=source[:split]+'fragColor=vec4(c,1.);}'
    bake=ctx.program(vertex_shader=vertex,fragment_shader=nebula)
    texture=ctx.texture((width,height),components=4)
    target=ctx.framebuffer(color_attachments=[texture])
    target.use();ctx.viewport=(0,0,width,height)
    bake['time']=0.;bake['resolution']=(width,height);bake['camera']=(0.,0.)
    quad.render(bake)
    # The playfield uses one baked background image. Leaving stars and meteors
    # in a second animated pass made the nebula appear to shift over time.
    static='''#version 330
uniform vec2 resolution;
uniform sampler2D nebula;
out vec4 fragColor;
void main(){fragColor=texture(nebula,gl_FragCoord.xy/resolution);}'''
    program=ctx.program(vertex_shader=vertex,fragment_shader=static)
    program['nebula']=1
    ctx.screen.use();target.delete();bake.delete()
    return program,texture
