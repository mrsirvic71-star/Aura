"""Generate a 1024x1024 New Year Aura app icon (pure stdlib PNG writer)."""
import zlib, struct, math, os

W = H = 1024
px = bytearray(W * H * 4)

def setp(x, y, r, g, b, a=255):
    if 0 <= x < W and 0 <= y < H:
        i = (y * W + x) * 4
        if a >= px[i+3]:
            px[i], px[i+1], px[i+2], px[i+3] = r, g, b, a

# Background: deep green radial glow into dark red corners
for y in range(H):
    for x in range(W):
        nx, ny = (x - W/2)/(W/2), (y - H/2)/(H/2)
        d = math.sqrt(nx*nx + ny*ny)
        t = min(1.0, d/1.3)
        r = int(8 + 120*t)
        g = int(48 - 28*t)
        b = int(34 + 8*t)
        setp(x, y, r, g, b)

# Rounded-square mask (icon shape) - fade corners to transparent
radius = 190
for y in range(H):
    for x in range(W):
        cx = min(max(x, radius), W-radius)
        cy = min(max(y, radius), H-radius)
        if math.hypot(x-cx, y-cy) > radius:
            i = (y*W+x)*4
            px[i+3] = 0

# Snowflake (6 arms) in gold/white at center
cx, cy = W/2, H/2
def line(x0,y0,x1,y1,thick,col):
    steps = int(max(abs(x1-x0), abs(y1-y0)))+1
    for s in range(steps+1):
        t=s/steps
        x=x0+(x1-x0)*t; y=y0+(y1-y0)*t
        for dy in range(-thick,thick+1):
            for dx in range(-thick,thick+1):
                if dx*dx+dy*dy<=thick*thick:
                    setp(int(x+dx),int(y+dy),*col)

arm = 300
thick = 9
for k in range(6):
    a = math.pi*k/3
    ex = cx + arm*math.cos(a)
    ey = cy + arm*math.sin(a)
    line(cx,cy,ex,ey,thick,(255,223,140))
    # small branches
    for f in (0.55, 0.78):
        bx = cx + arm*f*math.cos(a)
        by = cy + arm*f*math.sin(a)
        for sign in (-1,1):
            ba = a + sign*0.6
            line(bx,by, bx+70*math.cos(ba), by+70*math.sin(ba), 5, (255,240,200))
# center gem
for y in range(int(cy-26),int(cy+26)):
    for x in range(int(cx-26),int(cx+26)):
        if (x-cx)**2+(y-cy)**2 <= 26**2:
            setp(x,y,255,255,255)

# Sparse snow dots
import random
random.seed(7)
for _ in range(90):
    x = random.randint(40, W-40); y = random.randint(40, H-40)
    if math.hypot(x-cx, y-cy) < 360: continue
    r = random.randint(2,5)
    for dy in range(-r,r):
        for dx in range(-r,r):
            if dx*dx+dy*dy<=r*r:
                setp(x+dx,y+dy,255,255,255,200)

def chunk(t,d):
    return struct.pack('>I',len(d))+t+d+struct.pack('>I', zlib.crc32(t+d)&0xffffffff)
raw=bytearray()
for y in range(H):
    raw.append(0); raw.extend(px[y*W*4:(y+1)*W*4])
png=b'\x89PNG\r\n\x1a\n'
png+=chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,6,0,0,0))
png+=chunk(b'IDAT',zlib.compress(bytes(raw),9))
png+=chunk(b'IEND',b'')

out=r'C:\Users\alex_\Aura_Source\Aura\Resources\Assets.xcassets\AppIcon.appiconset\knifikwhite.png'
open(out,'wb').write(png)
# also replace other slots with same icon
for name in ['knifikblack.png','knifikwhite 1.png']:
    open(os.path.join(os.path.dirname(out),name),'wb').write(png)
print('icon written:', out, len(png))
