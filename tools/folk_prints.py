"""Original three-ink screen prints for the residents' T-shirts.

The RGB channels are independent stencils. The shader chooses the ink set
for each piece of fabric. Onest and PT Sans are bundled with the project.
"""
from io import BytesIO
from math import cos, sin, pi
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FONT = Path(__file__).resolve().parents[1]/'tex'
A, B, C = (255, 0, 0), (0, 255, 0), (0, 0, 255)
VOID = (0, 0, 0)
S = 2


class Screen:
    def __init__(self):
        self.art = Image.new('RGB', (300*S, 300*S), VOID)
        self.draw = ImageDraw.Draw(self.art)

    @staticmethod
    def coords(xy):
        return [(round(x*S), round(y*S)) for x, y in xy]

    def path(self, ink, *xy, width=4):
        self.draw.line(self.coords(xy), fill=ink, width=round(width*S), joint='curve')

    def fill(self, ink, *xy):
        self.draw.polygon(self.coords(xy), fill=ink)

    def dot(self, ink, x, y, radius, width=0):
        box = self.coords(((x-radius, y-radius), (x+radius, y+radius)))
        if width:
            self.draw.ellipse(box, outline=ink, width=round(width*S))
        else:
            self.draw.ellipse(box, fill=ink)

    def text(self, ink, x, y, label, size, alt=False, stroke=0):
        font = ImageFont.truetype(str(FONT/('PTSans-Bold.ttf' if alt else 'Onest.ttf')), size*S)
        if not alt:
            font.set_variation_by_axes([870])
        self.draw.text((x*S, y*S), label, font=font, anchor='mm', fill=ink,
                       stroke_width=round(stroke*S), stroke_fill=ink)

    def spark(self, x, y, r, ink):
        self.fill(ink, (x, y-r*1.3), (x+r*.23, y-r*.25), (x+r, y),
                  (x+r*.23, y+r*.25), (x, y+r*1.3), (x-r*.23, y+r*.25),
                  (x-r, y), (x-r*.23, y-r*.25))

    def flight(self, x, y, r, ink):
        self.fill(ink, (x-r, y-r*.27), (x-r*.54, y-r*.24), (x, y),
                  (x+r*.51, y-r*.37), (x+r, y-r*.43), (x+r*.52, y-r*.18),
                  (x, y+r*.25), (x-r*.6, y-r*.09))

    def spruce(self, x, y, h, ink):
        self.path(ink, (x, y), (x, y-h), width=h*.035)
        for t in (.26, .43, .60, .75, .88):
            r = (.024+.196*t)*h
            self.fill(ink, (x-r, y-h*(1.-t)), (x+.8, y-h*(1.-t+.36)),
                      (x+r, y-h*(1.-t)), (x, y-h*(1.-t+.06)))

    def team(self):
        self.text(A, 150, 61, 'ЛЕНИНОГОРСК', 28)
        self.path(C, (26, 83), (274, 83), width=7)
        self.text(C, 155, 159, '17', 183, True, 2)
        self.text(VOID, 148, 151, '17', 183, True, 4)
        self.text(A, 148, 151, '17', 183, True)
        for s in (-1, 1):
            for i in range(3):
                x, y = 150+s*91, 128+i*13
                self.path(B if i!=1 else C, (x, y), (x+s*(44-i*8), y), width=8)
        self.path(B, (46, 236), (254, 236), width=6)
        self.path(A, (79, 246), (221, 246), width=3)

    def derrick(self):
        self.dot(A, 150, 136, 108, width=6)
        self.dot(B, 150, 136, 96)
        for i in range(8):
            self.path(VOID, (54, 94+i*16), (247, 94+i*16), width=1.6+i*.96)
        self.flight(82, 94, 23, A)
        self.flight(105, 78, 13, A)
        for x, h in ((81, 49), (101, 68), (184, 45), (208, 77), (221, 57)):
            self.spruce(x, 189, h, C)
        # A lattice derrick over the lake shore.
        for s in (-1, 1):
            self.path(A, (144+s*8, 54), (144+s*31, 181), width=6)
        for i in range(5):
            r, y = 9+4*i, 62+i*24
            self.path(A, (144-r, y), (144+r+4, y+24), width=3)
            self.path(A, (144+r, y), (144-r-4, y+24), width=3)
            self.path(A, (144-r-3, y), (144+r+3, y), width=4)
        self.path(A, (129, 55), (159, 55), width=8)
        self.path(A, (57, 181), (241, 181), width=9)
        for i in range(4):
            self.path(C, (74+14*i, 193+11*i), (225-14*i, 193+11*i), width=5)
        self.text(A, 150, 268, 'ЛЕНИНОГОРСК', 23)

    def hills(self):
        self.dot(B, 178, 126, 76)
        for i in range(6):
            self.path(VOID, (95, 116+14*i), (263, 116+14*i), width=2+i)
        self.fill(C, (19, 151), (60, 117), (81, 125), (121, 106), (209, 147),
                  (252, 123), (281, 131), (281, 177), (19, 177))
        self.fill(A, (19, 164), (99, 145), (158, 177), (223, 148), (281, 159),
                  (281, 190), (19, 190))
        for x, h in ((39, 67), (55, 94), (76, 77), (101, 47), (231, 58), (246, 78), (267, 62)):
            self.spruce(x, 179, h, A)
        self.flight(119, 89, 29, A)
        self.flight(155, 74, 16, A)
        for i in range(5):
            self.path(C if i%2 else A, (23+17*i, 198+11*i), (276-21*i, 198+11*i), width=6)
            self.path(B, (145+6*i, 198+11*i), (216-5*i, 198+11*i), width=6)

    def cinema(self):
        for i in range(17):
            theta = -.98*pi+i*pi*.058
            self.path(B, (144+67*cos(theta), 143+67*sin(theta)),
                      (144+114*cos(theta), 143+114*sin(theta)), width=5 if i%2 else 3)
        self.fill(A, (85, 117), (182, 117), (182, 180), (85, 180))
        for x, y, radius in ((104, 89, 34), (172, 87, 30)):
            self.dot(A, x, y, radius)
            for i in range(5):
                theta = i*2*pi/5.
                self.dot(VOID, x+radius*.59*cos(theta), y+radius*.59*sin(theta), radius*.213)
            self.dot(B, x, y, 4)
        self.fill(A, (183, 142), (231, 114), (231, 184), (183, 155))
        self.text(VOID, 132, 146, '96', 48)
        self.path(C, (54, 194), (245, 194), width=6)
        self.text(A, 150, 225, 'АВГУСТ', 48)
        self.spark(58, 158, 13, B)
        self.spark(251, 125, 10, B)
        self.spark(232, 60, 8, C)

    def bouquet(self):
        flowers = ((79, 106, 34), (152, 72, 39), (218, 121, 29), (138, 155, 23))
        for x, y, radius in flowers:
            self.path(C, (x, y), (x*.74+41, 163), (162, 256), width=4)
        for x, y, s, w in ((141, 197, -1, 64), (167, 193, 1, 72), (151, 223, -1, 36),
                            (159, 230, 1, 52), (125, 161, -1, 66), (164, 151, 1, 38)):
            self.fill(C, (x, y), (x+s*w*.42, y-25), (x+s*w, y-29),
                      (x+s*w*.78, y-15), (x+s*w*.36, y-5))
            self.path(VOID, (x, y), (x+s*w*.71, y-19), width=2)
        for x, y, r in flowers:
            for i in range(9):
                a = i*2*pi/9.
                j, k = r*cos(a), r*sin(a)
                self.fill(A, (x, y), (x+j*.84-k*.24, y+k*.84+j*.24),
                          (x+j, y+k), (x+j*.87+k*.22, y+k*.87-j*.22))
            self.dot(B, x, y, r*.39)
        self.path(B, (144, 216), (181, 218), width=7)

    def fox(self):
        self.fill(B, (40, 43), (116, 87), (178, 87), (262, 43), (246, 154),
                  (194, 214), (150, 245), (106, 214), (54, 154))
        for s in (-1, 1):
            self.fill(A, (150+s*96, 71), (150+s*48, 101), (150+s*84, 132))
            self.fill(C, (150+s*92, 130), (150+s*132, 168), (150, 238),
                      (150+s*35, 169))
            self.path(A, (150+s*36, 152), (150+s*58, 163), (150+s*73, 149), width=5)
        self.fill(A, (125, 211), (175, 211), (150, 239))
        self.spark(145, 49, 18, A)
        self.spark(242, 220, 14, B)

    def bicycle(self):
        for x in (74, 220):
            self.dot(C, x, 178, 56, width=10)
            self.dot(A, x, 178, 7)
        self.path(A, (74, 178), (115, 111), (193, 103), (143, 178), (74, 178), width=8)
        self.path(A, (220, 178), (186, 84), (217, 74), width=8)
        self.path(A, (143, 178), (109, 87), width=8)
        self.dot(B, 141, 178, 14)
        self.path(B, (92, 86), (130, 84), width=10)
        self.path(B, (32, 99), (84, 99), width=6)
        self.path(B, (48, 84), (79, 84), width=5)
        self.spark(245, 85, 17, B)

    def kite(self):
        self.path(A, (130, 165), (118, 206), (68, 232), (42, 259), width=4)
        self.fill(B, (174, 34), (81, 83), (127, 178))
        self.fill(C, (174, 34), (234, 134), (127, 178))
        self.path(A, (174, 34), (127, 178), width=5)
        self.path(A, (81, 83), (234, 134), width=5)
        for x, y in ((126, 188), (100, 216), (59, 242)):
            self.fill(B, (x-18, y-13), (x+4, y), (x-17, y+9))
            self.fill(C, (x+21, y+11), (x-2, y), (x+17, y-13))
        self.spark(66, 143, 18, A)
        self.spark(208, 189, 14, B)
        self.flight(80, 56, 23, A)

    def swallows(self):
        self.flight(145, 184, 109, A)
        self.flight(215, 106, 63, C)
        self.flight(82, 111, 39, A)
        self.spark(224, 214, 17, B)
        self.spark(77, 201, 10, B)


def stencils():
    grid = Image.new('RGB', (768, 768))
    for i, method in enumerate((Screen.team, Screen.derrick, Screen.hills, Screen.cinema,
                                Screen.bouquet, Screen.fox, Screen.bicycle, Screen.kite, Screen.swallows)):
        cut = Screen()
        method(cut)
        small = cut.art.resize((256, 256), Image.Resampling.LANCZOS)
        grid.paste(small, (256*(i%3), 256*(i//3)))
    output = BytesIO()
    grid.save(output, 'PNG', compress_level=8)
    return output.getvalue()
