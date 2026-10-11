"""Stream textured effect quads in one GPU draw without per-sprite setters."""
from array import array
from PIL import Image
from arcade.gl import BufferDescription

VERTEX='''#version 330
in vec2 center; in vec2 size; in float angle; in vec4 tint; in vec4 rect;
out vec2 uv; out vec4 color;
void main(){
 vec2 corners[4]=vec2[4](vec2(-.5,-.5),vec2(.5,-.5),vec2(-.5,.5),vec2(.5,.5));
 vec2 corner=corners[gl_VertexID];vec2 p=corner*size;
 float a=radians(angle);float c=cos(a);float s=sin(a);
 p=center+vec2(c*p.x+s*p.y,-s*p.x+c*p.y);
 gl_Position=vec4(p/vec2(1280.,720.)*2.-1.,0.,1.);
 uv=rect.xy+(corner+.5)*rect.zw;color=tint;
}'''
FRAGMENT='''#version 330
uniform sampler2D atlas;in vec2 uv;in vec4 color;out vec4 fragColor;
void main(){fragColor=texture(atlas,uv)*color;}
'''

class EffectBatch:
    def __init__(self,ctx):
        self.ctx=ctx;self.values=array('f');self.slots={}
        self.atlas=ctx.texture((2048,2048),components=4)
        self.program=ctx.program(vertex_shader=VERTEX,fragment_shader=FRAGMENT)
        self.program['atlas']=0
        self.capacity=4096*13*4
        self.buffer=ctx.buffer(reserve=self.capacity,usage='stream')
        self.geometry=ctx.geometry([BufferDescription(self.buffer,'2f 2f 1f 4f 4f',
            ['center','size','angle','tint','rect'],instanced=True)])

    def emit(self,key,texture,x,y,width,height,color,angle):
        # A conservative rotated bound retains every visible effect pixel.
        extent=(abs(width)+abs(height))*.5
        if x+extent<0 or y+extent<0 or x-extent>1280 or y-extent>720:return
        uv=self.slots.get(key)
        if uv is None:
            index=len(self.slots)
            if index>=64:raise RuntimeError('Effect atlas capacity exceeded')
            image=texture.image
            if image.width>252 or image.height>252:image=image.resize((252,252))
            col,row=index%8,index//8;left,bottom=col*256+2,row*256+2
            self.atlas.write(image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes(),viewport=(left,bottom,image.width,image.height))
            uv=(left/2048,bottom/2048,image.width/2048,image.height/2048)
            self.slots[key]=uv
        self.values.extend((x,y,max(.1,width),max(.1,height),angle,
            color[0]/255,color[1]/255,color[2]/255,(color[3] if len(color)>3 else 255)/255,*uv))

    def flush(self):
        if not self.values:return
        data=self.values.tobytes()
        if len(data)>self.capacity:
            self.capacity=max(len(data),self.capacity*2);self.buffer.orphan(self.capacity)
        self.buffer.write(data)
        self.atlas.use(0)
        previous=self.ctx.blend_func
        self.ctx.blend_func=self.ctx.BLEND_DEFAULT
        try:
            with self.ctx.enabled(self.ctx.BLEND):
                self.geometry.render(self.program,mode=self.ctx.TRIANGLE_STRIP,vertices=4,instances=len(self.values)//13)
        finally:self.ctx.blend_func=previous
        del self.values[:]
