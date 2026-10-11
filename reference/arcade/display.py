"""Fixed logical arena fitted into any window/framebuffer aspect ratio."""
from config import WIDTH,HEIGHT

def framebuffer_size(window):
    """Return the size OpenGL actually presents to.

    On Windows with DPI scaling, pyglet's reported framebuffer size can be
    larger than the framebuffer Arcade is currently drawing into.  Using the
    screen framebuffer keeps letterboxing, render targets and mouse mapping
    in the same coordinate space.
    """
    screen=getattr(getattr(window,'ctx',None),'screen',None)
    size=getattr(screen,'size',None)
    if size and size[0]>0 and size[1]>0:return int(size[0]),int(size[1])
    width=getattr(screen,'width',0);height=getattr(screen,'height',0)
    if width>0 and height>0:return int(width),int(height)
    return tuple(map(int,window.get_framebuffer_size()))

def fit(width,height):
    scale=min(width/WIDTH,height/HEIGHT)
    w=max(1,round(WIDTH*scale));h=max(1,round(HEIGHT*scale))
    return (width-w)//2,(height-h)//2,w,h

def unproject(x,y,width,height,frame_width,frame_height):
    left,bottom,w,h=fit(frame_width,frame_height)
    px=x*frame_width/max(1,width);py=y*frame_height/max(1,height)
    return (px-left)*WIDTH/w,(py-bottom)*HEIGHT/h
