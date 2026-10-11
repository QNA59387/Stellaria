"""Split the approved transparent concept sheets into runtime UI sprites."""
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parent
CONCEPT=ROOT/'assets'/'concepts'
OUT=ROOT/'assets'/'ui'

CHESTS=('common','uncommon','rare','epic','legendary','mythic','divine','special')
BADGES=('score','survival','kills','damage','combo','mid_speed','final_speed','rush','chests','cards','powers','level')
BADGE_TIERS=('locked','bronze','silver','gold','diamond','red_diamond')

def cell(image,col,row,cols,rows,padding=10):
    left=round(image.width*col/cols);right=round(image.width*(col+1)/cols)
    top=round(image.height*row/rows);bottom=round(image.height*(row+1)/rows)
    part=image.crop((left,top,right,bottom))
    alpha=part.getchannel('A');bounds=alpha.getbbox()
    if not bounds:raise ValueError(f'empty cell {col},{row}')
    part=part.crop(bounds)
    canvas=Image.new('RGBA',(part.width+padding*2,part.height+padding*2),(0,0,0,0))
    canvas.alpha_composite(part,(padding,padding))
    return canvas

def bounded_cell(image,left,right,top,bottom,padding=8,alpha_threshold=0):
    part=image.crop((left,top,right,bottom))
    alpha=part.getchannel('A')
    bounds=alpha.point(lambda value:255 if value>alpha_threshold else 0).getbbox()
    if not bounds:raise ValueError(f'empty bounds {(left,right,top,bottom)}')
    part=part.crop(bounds);canvas=Image.new('RGBA',(part.width+padding*2,part.height+padding*2),(0,0,0,0))
    canvas.alpha_composite(part,(padding,padding));return canvas

def main():
    chest_out=OUT/'chests';badge_out=OUT/'badges'
    chest_out.mkdir(parents=True,exist_ok=True);badge_out.mkdir(parents=True,exist_ok=True)
    chests=Image.open(CONCEPT/'treasure-chests-rarity-v3.png').convert('RGBA')
    # Adjacent silhouettes overlap in the source sheet. Start each band after
    # the previous chest's last visible pixels, then ignore isolated faint alpha
    # noise when finding the vertical bounds.
    chest_bands=((0,246),(270,490),(514,724),(772,980),(1042,1300),(1302,1540),(1558,1840),(1855,2172))
    for col,name in enumerate(CHESTS):
        left,right=chest_bands[col]
        sprite=bounded_cell(chests,left,right,0,chests.height,12,16)
        sprite.save(chest_out/f'chest_{name}.png')
    badges=Image.open(CONCEPT/'achievement-badges-red-diamond-v3.png').convert('RGBA')
    # The generated badge sheet is centered rather than spanning the full canvas.
    # These bands are derived from its six non-transparent column projections.
    xbands=((299,426),(437,564),(573,701),(710,839),(841,975),(979,1118))
    y0,y1=0,1121
    for row,name in enumerate(BADGES):
        top=round(y0+(y1-y0)*row/12);bottom=round(y0+(y1-y0)*(row+1)/12)
        for col,tier in enumerate(BADGE_TIERS):
            left,right=xbands[col];bounded_cell(badges,left,right,top,bottom,8).save(badge_out/f'badge_{name}_{tier}.png')
    print(f'wrote {len(CHESTS)} chests and {len(BADGES)*len(BADGE_TIERS)} badges to {OUT}')

if __name__=='__main__':main()
