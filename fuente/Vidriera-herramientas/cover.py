import sys; sys.path.insert(0,"/home/claude/tools")
from sim import Sim
import cairocffi as cairo
s=Sim(512,512); c=s.c
s.lua.execute("""
local A=require('arte'); local J=require('juego'); local lg=love.graphics
function COVER()
 lg.clear(0.055,0.05,0.12)
 A.rose(256,300,330,10,0,1.5)
 local S=51.2
 local function pc(p,r,x,y) for _,c in ipairs(J.SHAPES[p][r]) do A.glass((x+c[1])*S,y+c[2]*S,S,p,1,0.05) end end
 local y0=252
 pc(3,3,3,124-S)
 pc(6,1,0,y0) pc(2,1,3,y0) pc(5,1,6,y0) pc(1,2,7,y0+S)
 A.glass(9*S,y0,S,4) A.glass(9*S,y0+S,S,4)
 for y=2,5 do for x=0,9 do A.glass(x*S,y0+y*S,S,(x*3+y*5)%7+1) end end
end""")
s.lua.globals().COVER()
c.select_font_face("DejaVu Sans",cairo.FONT_SLANT_NORMAL,cairo.FONT_WEIGHT_BOLD); c.set_font_size(84)
e=c.text_extents("VIDRIERA"); f=84*468/e[2]; c.set_font_size(f); e=c.text_extents("VIDRIERA")
c.move_to(256-e[2]/2-e[0],112); c.text_path("VIDRIERA")
c.set_source_rgb(.05,.04,.1); c.set_line_width(20); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke_preserve()
c.set_source_rgb(1,.9,.62); c.fill()
s.surf.write_to_png("/home/claude/vidriera/cover.png")
