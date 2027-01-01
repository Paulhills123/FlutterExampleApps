class_name Kit extends RefCounted
# Machines, laboratory furniture and office things for the rooms, drawn here from simple shapes, so they cost little on a phone. No real maker's design.
# Each stands on 0, its long side along x, its front at +z. Things that hang on a wall look along x. SIZE: half length and half depth that stop people.
const SIZE := {lathe = [.95, .42], mill = [.6, .55], drill = [.35, .4], grinder = [.35, .3], bench = [.85, .42], weldtable = [.7, .45], gas = [.35, .25], engine = [1., .5], compressor = [.8, .35], panel = [.7, .22], tank = [.75, .55], pumpset = [.7, .35], flume = [2.1, .32], utm = [.8, .5], cubes = [.5, .4], mixer = [.55, .5], sieve = [.3, .3], oven = [.45, .4], motor = [.9, .35], ebench = [.85, .4], medbed = [1., .45], draft = [.6, .42], labbench = [1.2, .5], counter = [.72, .35], monitor = [.25, .25], table = [.7, .38], rack = [.3, .25], cabinet2 = [.5, .25], shelf2 = [.6, .18], basin = [.6, .28]}
const STEEL := Color(.62, .64, .67); const DARK := Color(.12, .12, .13); const GREEN := Color(.22, .4, .34); const BLUE := Color(.16, .32, .55); const RED := Color(.62, .13, .1); const YELLOW := Color(.85, .62, .1); const GREY := Color(.5, .53, .55); const GLASS := Color(.55, .75, .8)
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)

static func draw(k: String, p) -> bool:
	match k:
		"lathe":
			for x in [-.68, .62]: p.box(V(x, .36, 0), V(.42, .72, .5), GREEN, 5)
			p.box(V(0, .12, .02), V(1., .1, .56), GREY, 9); for z in [-.1, .1]: p.box(V(.1, .8, z), V(1.5, .1, .09), STEEL, 9)
			p.box(V(-.68, .98, 0), V(.5, .5, .44), GREEN, 5); p.cyl(V(-.38, 1.02, 0), .15, .1, STEEL, 9, 0, 14); p.box(V(.12, .9, .02), V(.3, .1, .46), GREEN, 5); p.box(V(.12, 1., .1), V(.14, .1, .14), STEEL, 9); p.cyl(V(.12, .86, .28), .08, .03, STEEL, 9, 2)
			p.box(V(.66, .96, 0), V(.32, .26, .24), GREEN, 5); p.cyl(V(.87, .98, 0), .09, .03, STEEL, 9, 0); p.cyl(V(.42, 1.02, 0), .03, .2, STEEL, 9, 0, 8); p.box(V(-.7, 1.27, .05), V(.34, .08, .2), DARK, 5); for i in 3: p.cyl(V(-.82 + i * .12, 1.06, .23), .025, .03, [RED, YELLOW, STEEL][i], 5, 2, 8)
		"mill":
			p.box(V(0, .1, 0), V(.9, .2, .9), GREEN, 5); p.box(V(0, .85, -.25), V(.44, 1.5, .4), GREEN, 5); p.box(V(0, 1.68, .02), V(.4, .34, .95), GREEN, 5); p.cyl(V(0, 1.38, .32), .1, .3, STEEL, 9); p.cyl(V(0, 1.2, .32), .02, .12, STEEL, 9, 1, 8); p.box(V(0, .7, .28), V(.36, .4, .4), GREEN, 5); p.box(V(0, .95, .28), V(1.15, .07, .3), STEEL, 9); p.box(V(.05, 1.03, .28), V(.22, .1, .18), DARK, 9); p.cyl(V(.62, .95, .28), .09, .03, STEEL, 9, 0); p.cyl(V(0, .7, .52), .1, .03, STEEL, 9, 2); p.cyl(V(0, 2., -.2), .13, .3, GREY, 9)
		"drill":
			p.box(V(0, .05, 0), V(.5, .1, .6), GREEN, 5); p.cyl(V(0, .95, -.14), .055, 1.75, STEEL, 9, 1, 12); p.cyl(V(0, .95, .08), .18, .05, STEEL, 9, 1, 14); p.box(V(0, 1.62, .02), V(.26, .32, .6), GREEN, 5); p.cyl(V(0, 1.36, .14), .035, .22, STEEL, 9, 1, 8); p.cyl(V(0, 1.2, .14), .012, .12, STEEL, 9, 1, 6); p.cyl(V(0, 1.84, .05), .16, .14, YELLOW, 5, 1, 14); for i in 3: var t := i * TAU / 3.; p.cyl(V(.2, 1.5 + cos(t) * .11, .05 + sin(t) * .11), .018, .05, DARK, 5, 0, 6)
			p.cyl(V(.17, 1.5, .05), .03, .1, STEEL, 9, 0, 8)
		"grinder": p.box(V(0, .42, 0), V(.3, .84, .28), GREY, 5); p.cyl(V(0, 1., 0), .11, .3, GREEN, 5, 0, 12); for x in [-.24, .24]: p.cyl(V(x, 1., 0), .13, .05, Color(.36, .36, .38), 6, 0, 14); p.box(V(x, 1.06, -.02), V(.08, .22, .28), GREEN, 5); p.box(V(x, .92, .17), V(.1, .02, .08), STEEL, 9)
		"bench":
			p.box(V(0, .82, 0), V(1.7, .08, .8), Color(.6, .44, .28), 3); for x in [-.76, .76]: for z in [-.33, .33]: p.box(V(x, .4, z), V(.08, .8, .08), BLUE, 9)
			p.box(V(0, .2, 0), V(1.5, .04, .66), Color(.5, .38, .25), 3); p.box(V(-.55, .92, .24), V(.16, .12, .2), BLUE, 5); p.box(V(-.55, 1., .3), V(.18, .08, .05), STEEL, 9); p.box(V(-.55, 1., .38), V(.18, .08, .04), STEEL, 9); p.cyl(V(-.55, .93, .46), .015, .22, STEEL, 9, 0, 6)
			p.box(V(.45, .93, -.12), V(.42, .14, .22), RED, 5); p.cyl(V(.45, 1.03, -.12), .012, .24, DARK, 5, 0, 6); p.box(V(.1, .875, .1), V(.3, .02, .05), STEEL, 9); p.box(V(.18, .875, .2), V(.22, .02, .03), YELLOW, 5)
		"weldtable":
			p.box(V(0, .8, 0), V(1.35, .05, .8), GREY, 9); for x in [-.6, .6]: for z in [-.33, .33]: p.box(V(x, .39, z), V(.06, .78, .06), DARK, 9)
			p.box(V(-.4, .28, 0), V(.42, .5, .5), BLUE, 5); p.box(V(-.4, .4, .26), V(.2, .1, .02), DARK, 8); p.box(V(.1, .86, .1), V(.6, .05, .05), DARK, 9); p.box(V(.1, .92, .02), V(.05, .12, .3), DARK, 9); p.box(V(.45, .9, -.1), V(.22, .16, .2), DARK, 5); p.box(V(.45, .93, .01), V(.14, .06, .02), GREEN, 5)
		"gas":
			for q in [[-.15, Color(.12, .22, .16)], [.15, Color(.5, .1, .1)]]: p.cyl(V(q[0], .68, 0), .12, 1.3, q[1], 5, 1, 12); p.cyl(V(q[0], 1.38, 0), .12, .1, q[1], 5, 1, 12, .05); p.cyl(V(q[0], 1.48, 0), .035, .1, YELLOW, 9, 1, 8); p.cyl(V(q[0], 1.5, .08), .04, .03, STEEL, 5, 2, 8)
			p.box(V(0, .04, 0), V(.62, .05, .34), DARK, 9); p.box(V(0, .95, -.15), V(.56, .05, .03), DARK, 9)
		"engine": # an engine on a test stand, with its radiator, belt wheel and dials
			for x in [-.75, .75]: for z in [-.32, .32]: p.box(V(x, .22, z), V(.07, .44, .07), YELLOW, 9)
			for z in [-.32, .32]: p.box(V(0, .46, z), V(1.6, .08, .07), YELLOW, 9)
			p.box(V(0, .72, 0), V(.8, .42, .42), GREY, 9); p.box(V(0, 1., 0), V(.74, .14, .3), RED, 5); p.box(V(0, 1.09, 0), V(.6, .05, .16), RED, 5); for i in 4: p.cyl(V(-.27 + i * .18, .92, .26), .035, .2, Color(.42, .32, .25), 9, 2, 8); p.cyl(V(-.27 + i * .18, 1.13, 0), .02, .06, DARK, 5, 1, 6)
			p.cyl(V(0, .88, .36), .05, .8, Color(.42, .32, .25), 9, 0, 8); p.cyl(V(.45, .7, 0), .17, .06, STEEL, 9, 0, 14); p.box(V(-.72, .82, 0), V(.12, .6, .62), DARK, 9); p.cyl(V(-.54, 1.02, .05), .03, .3, DARK, 5, 0, 8); p.cyl(V(.72, .74, 0), .2, .34, BLUE, 5, 0, 14)
		"compressor":
			p.cyl(V(0, .5, 0), .26, 1.3, RED, 5, 0, 14)
			for x in [-.65, .65]: p.cyl(V(x, .5, 0), .2, .06, RED, 5, 0, 14)
			for x in [-.45, .45]: for z in [-.2, .2]: p.box(V(x, .16, z), V(.06, .32, .06), DARK, 9)
			p.box(V(-.3, .88, 0), V(.3, .26, .24), DARK, 9); p.cyl(V(-.3, 1.08, 0), .08, .2, GREY, 9, 1, 10); p.cyl(V(.25, .88, 0), .11, .34, GREY, 9, 0, 12); p.box(V(-.02, .92, .16), V(.8, .34, .03), DARK, 9); p.cyl(V(.5, .82, .06), .05, .03, Color.WHITE, 5, 2, 10)
		"panel":
			p.box(V(0, .95, 0), V(1.35, 1.9, .34), Color(.72, .75, .74), 5); for i in 3: p.box(V(-.44 + i * .44, 1.5, .175), V(.3, .24, .012), Color(.95, .95, .9), 5); p.box(V(-.42 + i * .44, 1.48, .185), V(.012, .16, .008), RED, 5); p.cyl(V(-.44 + i * .44, 1.22, .18), .035, .03, [RED, YELLOW, GREEN][i], 4, 2, 8); p.cyl(V(-.44 + i * .44, 1.02, .19), .045, .04, DARK, 5, 2, 10); p.box(V(-.44 + i * .44, .7, .175), V(.3, .3, .012), DARK, 5)
			for i in 10: p.cyl(V(-.55 + i % 5 * .27, .62 + i / 5 * .15, .19), .016, .02, [RED, YELLOW, BLUE][i % 3], 5, 2, 6)
		"tank":
			for x in [-.7, .7]: for z in [-.5, .5]: p.box(V(x, .6, z), V(.06, 1.2, .06), STEEL, 9)
			p.box(V(0, .52, 0), V(1.42, .06, 1.02), STEEL, 9); p.box(V(0, .84, 0), V(1.34, .58, .94), Color(.2, .48, .6), 11); p.box(V(0, 1.2, 0), V(1.44, .05, 1.04), STEEL, 9); p.cyl(V(.5, .3, .3), .04, .5, BLUE, 9, 1, 8); p.cyl(V(.5, .32, .42), .07, .03, RED, 5, 2, 10)
		"pumpset":
			p.box(V(0, .08, 0), V(1.3, .12, .5), DARK, 9); p.cyl(V(-.32, .38, 0), .2, .5, BLUE, 5, 0, 14); for i in 5: p.cyl(V(-.5 + i * .09, .38, 0), .215, .02, BLUE, 5, 0, 14)
			p.cyl(V(.05, .38, 0), .04, .3, STEEL, 9, 0, 8); p.cyl(V(.32, .38, 0), .22, .16, GREEN, 5, 0, 14); p.cyl(V(.5, .38, 0), .08, .3, GREEN, 5, 0, 10); p.cyl(V(.32, .85, 0), .06, .6, GREEN, 5, 1, 10); p.cyl(V(.32, 1.16, 0), .1, .03, STEEL, 9, 1, 10); p.cyl(V(.32, .9, .1), .06, .03, Color.WHITE, 5, 2, 10)
		"flume": # a long glass channel with water
			for x in [-1.9, -.65, .65, 1.9]: for z in [-.22, .22]: p.box(V(x, .42, z), V(.06, .84, .06), BLUE, 9)
			p.box(V(0, .87, 0), V(4., .07, .5), BLUE, 9); p.box(V(0, 1., 0), V(3.6, .2, .4), Color(.2, .48, .6), 11); for z in [-.23, .23]: p.box(V(0, 1.27, z), V(4., .04, .04), STEEL, 9); for i in 5: p.box(V(-1.9 + i * .95, 1.08, z), V(.04, .38, .04), STEEL, 9)
			p.box(V(-1.95, .75, 0), V(.3, .9, .56), GREY, 9); p.box(V(1.95, .75, 0), V(.3, .9, .56), GREY, 9); p.box(V(.2, 1.1, 0), V(.05, .36, .4), YELLOW, 5)
		"utm": # a press that breaks samples
			p.box(V(-.25, .35, 0), V(.8, .7, .8), Color(.75, .77, .74), 5); for x in [-.52, .02]: p.cyl(V(x, 1.35, 0), .045, 1.4, STEEL, 9, 1, 10)
			p.box(V(-.25, 2.1, 0), V(.8, .18, .4), BLUE, 5); p.box(V(-.25, 1.5, 0), V(.74, .18, .36), BLUE, 5); p.cyl(V(-.25, 1.34, 0), .12, .16, STEEL, 9, 1, 12); p.cyl(V(-.25, .76, 0), .16, .1, STEEL, 9, 1, 12); p.box(V(-.25, .92, 0), V(.2, .2, .2), Color(.66, .65, .62), 6)
			p.box(V(.52, .6, 0), V(.5, 1.2, .5), Color(.75, .77, .74), 5); p.cyl(V(.52, 1.42, .1), .2, .08, Color.WHITE, 5, 2, 16); p.box(V(.55, 1.45, .145), V(.012, .16, .01), RED, 5); p.box(V(.52, .95, .255), V(.3, .16, .01), DARK, 8)
		"cubes": p.box(V(0, .08, 0), V(1., .16, .8), Color(.55, .42, .28), 3); for i in 15: var y := i / 8; p.box(V(-.36 + i % 4 * .24, .27 + y * .21, -.24 + i % 8 / 4 * .26), V(.2, .2, .2), Color(.62, .61, .58) * (.9 + .04 * (i % 4)), 6)
		"mixer":
			for x in [-.3, .3]: p.box(V(x, .4, 0), V(.06, .8, .5), YELLOW, 9); p.cyl(V(x * 1.3, .22, -.2), .2, .07, DARK, 5, 0, 12)
			p.cyl(V(0, .85, 0), .4, .4, YELLOW, 5, 1, 16); p.cyl(V(0, 1.17, 0), .4, .24, YELLOW, 5, 1, 16, .24); p.cyl(V(0, .63, 0), .3, .06, DARK, 9, 1, 16); p.cyl(V(.48, .85, 0), .15, .03, STEEL, 9, 0, 12)
		"sieve":
			p.box(V(0, .3, 0), V(.5, .6, .5), BLUE, 5)
			for i in 6: p.cyl(V(0, .66 + i * .085, 0), .16, .075, STEEL if i % 2 else YELLOW, 9, 1, 16)
			for x in [-.2, .2]: p.cyl(V(x, .95, 0), .012, .75, DARK, 9, 1, 6)
			p.box(V(0, 1.24, 0), V(.44, .03, .06), DARK, 9)
		"oven": p.box(V(0, .8, 0), V(.8, 1.6, .7), Color(.8, .82, .82), 5); p.box(V(0, .95, .36), V(.68, .9, .03), STEEL, 9); p.box(V(-.28, .95, .39), V(.03, .4, .04), DARK, 9); p.box(V(0, 1.5, .355), V(.5, .1, .01), DARK, 8)
		"motor": # motor and generator on one shaft
			p.box(V(0, .3, 0), V(1.7, .6, .56), Color(.68, .7, .7), 5); for q in [[-.45, BLUE], [.45, GREEN]]: p.cyl(V(q[0], .84, 0), .21, .5, q[1], 5, 0, 16); p.cyl(V(q[0] - .27, .84, 0), .18, .05, q[1], 5, 0, 16); p.box(V(q[0], 1.08, 0), V(.18, .1, .16), q[1], 5); p.cyl(V(q[0] - .1, .84, 0), .22, .02, q[1], 5, 0, 16); p.cyl(V(q[0] + .1, .84, 0), .22, .02, q[1], 5, 0, 16)
			p.cyl(V(0, .84, 0), .035, .5, STEEL, 9, 0, 8); for i in 3: p.box(V(-.5 + i * .5, .45, .285), V(.24, .18, .01), Color(.95, .95, .9), 5)
		"ebench": # an electronics bench: scope, supply, soldering iron, a shelf above
			p.box(V(0, .78, 0), V(1.7, .05, .78), Color(.8, .84, .86), 5); for x in [-.8, .8]: p.box(V(x, .38, 0), V(.05, .76, .7), GREY, 9); p.box(V(x, 1.15, -.32), V(.05, .7, .05), GREY, 9)
			p.box(V(0, 1.42, -.28), V(1.66, .03, .26), Color(.8, .84, .86), 5); p.box(V(-.42, .94, -.14), V(.38, .24, .24), Color(.85, .86, .82), 5); p.box(V(-.48, .95, -.014), V(.2, .16, .01), Color.WHITE, 8); for i in 4: p.cyl(V(-.3, .87 + i * .045, -.01), .012, .02, DARK, 5, 2, 6)
			p.box(V(.12, .9, -.14), V(.28, .17, .24), DARK, 5); p.box(V(.12, .93, -.014), V(.2, .06, .01), RED, 4); p.box(V(.3, .812, .16), V(.34, .012, .22), Color(.1, .36, .2), 5); for i in 6: p.box(V(.18 + i * .05, .83, .1 + .06 * (i % 3)), V(.03, .02, .03), [DARK, YELLOW, STEEL][i % 3], 5)
			p.cyl(V(.66, .84, .05), .05, .08, BLUE, 5, 1, 8); p.cyl(V(.66, .93, .05), .012, .14, YELLOW, 5, 1, 6); p.box(V(-.3, 1.52, -.28), V(.3, .16, .2), YELLOW, 5); p.box(V(.3, 1.5, -.28), V(.5, .12, .18), GREY, 5)
		"medbed":
			p.box(V(0, .56, 0), V(1.95, .08, .84), STEEL, 9); p.box(V(0, .67, 0), V(1.9, .14, .8), Color(.55, .72, .82), 5); p.box(V(.72, .8, 0), V(.36, .1, .5), Color.WHITE, 5); for x in [-.85, .85]: for z in [-.36, .36]: p.box(V(x, .3, z), V(.05, .5, .05), STEEL, 9); p.cyl(V(x, .05, z), .05, .04, DARK, 5, 2, 8)
			for x in [-.98, .98]: p.box(V(x, .8, 0), V(.04, .5, .8), STEEL, 9)
		"monitor": p.cyl(V(0, .04, 0), .24, .04, DARK, 5, 1, 12); p.cyl(V(0, .7, 0), .02, 1.3, STEEL, 9, 1, 8); p.box(V(0, 1.4, 0), V(.4, .3, .1), Color(.88, .9, .9), 5); p.box(V(0, 1.41, .055), V(.32, .2, .01), Color.WHITE, 8)
		"draft": # a tilted drawing board on a stand
			for x in [-.45, .45]: p.box(V(x, .42, 0), V(.05, .84, .05), DARK, 9); p.box(V(x, .03, 0), V(.05, .05, .6), DARK, 9)
			var t := .42; for q in [[0., 1.25, .03, .85, Color(.72, .56, .38), 3], [.02, .84, .004, .6, Color.WHITE, 5]]: var y: float = .93 + q[0]; var a := V(q[1] / 2., 0, 0); var b: Vector3 = V(0, -sin(t), cos(t)) * q[3] * .5; var m := V(0, y, 0); p.face([m - a - b, m + a - b, m + a + b, m - a + b], Vector3(0, cos(t), sin(t)), q[4], q[5]); if q[5] == 3: p.face([m - a - b, m + a - b, m + a + b, m - a + b], -Vector3(0, cos(t), sin(t)), q[4], 3)
			p.box(V(.05, .96, .02), V(1.1, .012, .04), Color(.75, .6, .3), 5)
		"labbench": # an island with sinks, taps, glass and a microscope
			p.box(V(0, .43, 0), V(2.3, .82, .84), Color(.86, .85, .8), 5); p.box(V(0, .88, 0), V(2.4, .05, .98), Color(.16, .17, .18), 5); for i in 4: p.box(V(-.86 + i * .57, .48, .425), V(.02, .6, .01), GREY, 5); p.box(V(-.86 + i * .57, .48, -.425), V(.02, .6, .01), GREY, 5)
			p.box(V(0, .912, 0), V(.42, .01, .34), STEEL, 9); p.cyl(V(0, 1.05, -.2), .014, .3, STEEL, 9, 1, 6); p.cyl(V(0, 1.2, -.12), .012, .16, STEEL, 9, 2, 6)
			for q in [[-.9, .2, .05, .1], [-.75, -.25, .035, .16], [-.55, .25, .06, .14], [.45, -.28, .04, .18], [.6, .2, .055, .1]]: p.cyl(V(q[0], .91 + q[3] / 2., q[1]), q[2], q[3], GLASS, 11, 1, 10, q[2] * .55); p.cyl(V(q[0], .92 + q[3] * .2, q[1]), q[2] * .9, q[3] * .4, [Color(.2, .5, .7), Color(.7, .3, .5), Color(.75, .6, .15)][int(q[0] * 20.) & 1], 5, 1, 10)
			for s in [-1., 1.]: p.box(V(.95 * s, .93, .22 * s), V(.16, .03, .2), DARK, 5); p.box(V(.95 * s, 1.06, .14 * s), V(.05, .26, .05), Color.WHITE, 5); p.cyl(V(.95 * s, 1.16, .2 * s), .025, .2, DARK, 5, 1, 8); p.box(V(.95 * s, 1.01, .22 * s), V(.12, .015, .12), DARK, 9)
		"glass": # shelves of bottles for a wall
			for y in [1.3, 1.65]: p.box(V(.1, y, 0), V(.2, .025, 1.5), Color.WHITE, 3); for i in 9: p.cyl(V(.1, y + .09, -.62 + i * .155), .04, .15, [Color(.35, .18, .06), GLASS, Color.WHITE][(i + int(y * 10.)) % 3], 11, 1, 8, .03)
		"toolwall":
			p.box(V(0, 1.55, 0), V(.03, 1., 2.1), Color(.55, .42, .28), 3)
			for i in 9: var z := -.9 + i * .22; var h: float = [.34, .3, .26, .22, .18][i % 5]; p.box(V(.03, 1.78, z), V(.02, h, .035), STEEL, 9); p.box(V(.03, 1.78 + h / 2., z), V(.024, .05, .07), STEEL, 9); p.box(V(.035, 1.32, z), V(.03, .16, .035), [RED, YELLOW, BLUE][i % 3], 5); p.box(V(.03, 1.2, z), V(.016, .14, .016), STEEL, 9)
		"poster": p.box(V(0, 1.55, 0), V(.012, .9, .65), Color(.95, .95, .92), 5); p.box(V(.008, 1.9, 0), V(.004, .1, .55), BLUE, 5); for i in 4: p.box(V(.008, 1.7 - i * .14, -.05 * (i % 2)), V(.004, .05, .42), [GREY, RED, GREY, GREEN][i], 5)
		"cabinet2": p.box(V(0, .66, 0), V(.95, 1.32, .46), GREY, 9); for i in 8: p.box(V(-.235 + .47 * (i % 2), .2 + .31 * (i / 2), .235), V(.44, .285, .012), Color(.62, .66, .67), 9); p.box(V(-.235 + .47 * (i % 2), .27 + .31 * (i / 2), .25), V(.12, .02, .02), DARK, 5)
		"shelf2":
			p.box(V(0, 1., -.13), V(1.2, 2., .02), Color(.55, .38, .24), 3)
			for x in [-.6, .6]: p.box(V(x, 1., 0), V(.03, 2., .3), Color(.55, .38, .24), 3)
			for i in 5: p.box(V(0, .06 + i * .47, 0), V(1.2, .03, .3), Color(.55, .38, .24), 3)
			for i in 34: var y := i % 4; var x := -.53 + (i / 4) * .13; var h := .2 + .03 * ((i * 7) % 5); p.box(V(x, .08 + y * .47 + h / 2., .02), V(.05 + .02 * (i % 3), h, .2), [Color(.4, .08, .08), Color(.1, .2, .42), Color(.12, .34, .18), Color(.7, .55, .2), Color(.8, .78, .7)][(i * 3 + y) % 5], 5)
		"papers": p.box(V(-.25, .775, .05), V(.21, .03, .3), Color(.95, .95, .92), 5); p.box(V(.02, .77, .12), V(.21, .015, .3), Color(.92, .9, .8), 5, .2); p.box(V(.45, .79, -.1), V(.24, .06, .17), BLUE, 5, -.15); p.cyl(V(-.5, .81, -.16), .035, .1, RED, 5, 1, 8); p.cyl(V(-.5, .88, -.16), .008, .14, YELLOW, 5, 1, 5)
		"tray": p.box(V(.3, .8, -.05), V(.26, .1, .34), DARK, 5); p.box(V(.3, .84, -.05), V(.21, .06, .3), Color(.95, .95, .92), 5); p.box(V(-.4, .78, .05), V(.26, .03, .2), DARK, 5)
		"crates": for q in [[-.3, .2, .1, .4], [.18, .16, .05, .32], [-.2, .53, .08, .28], [.45, .15, -.1, .3]]: p.box(V(q[0], q[1], q[2]), V(q[3], q[3], q[3]), Color(.62, .47, .3), 3, q[0])
		"basin":
			p.box(V(0, .82, 0), V(1.2, .05, .5), Color(.85, .85, .83), 5); for x in [-.3, .3]: p.cyl(V(x, .84, .03), .17, .05, Color.WHITE, 5, 1, 14); p.cyl(V(x, .872, .03), .13, .012, Color(.7, .73, .74), 5, 1, 14); p.cyl(V(x, .95, -.16), .015, .2, STEEL, 9, 1, 6); p.cyl(V(x, 1.04, -.1), .012, .14, STEEL, 9, 2, 6)
			p.box(V(0, 1.5, -.22), V(1.1, .6, .02), Color(.75, .82, .85), 9)
		"stall":
			for x in [-.5, .5]: p.box(V(x, 1.1, 0), V(.04, 1.8, 1.3), Color(.6, .68, .72), 5)
			p.box(V(.02, 1.1, .64), V(.72, 1.8, .03), Color(.5, .6, .66), 5); p.box(V(0, .2, -.35), V(.36, .4, .5), Color.WHITE, 5); p.box(V(0, .62, -.56), V(.4, .4, .18), Color.WHITE, 5)
		"sofa": p.box(V(0, .25, 0), V(.8, .34, 1.9), Color.WHITE, 0); p.box(V(-.32, .62, 0), V(.2, .5, 1.9), Color.WHITE, 0); for z in [-.88, .88]: p.box(V(0, .42, z), V(.8, .36, .16), Color.WHITE, 0)
		"lectern": p.box(V(0, .55, 0), V(.4, 1.1, .5), Color(.42, .28, .17), 3); p.box(V(-.03, 1.13, 0), V(.5, .04, .62), Color(.42, .28, .17), 3); p.cyl(V(.12, 1.28, .1), .01, .3, DARK, 5, 1, 6)
		"clock": p.cyl(V(.02, 2.35, 0), .16, .04, Color.WHITE, 5, 0, 18); p.box(V(.045, 2.4, 0), V(.006, .1, .014), DARK, 5); p.box(V(.045, 2.35, .04), V(.006, .014, .08), DARK, 5)
		"fire": p.cyl(V(.1, .95, 0), .075, .42, RED, 5, 1, 12); p.cyl(V(.1, 1.2, 0), .03, .08, DARK, 5, 1, 8); p.box(V(.004, 1.5, 0), V(.008, .22, .2), RED, 5)
		"spin": p.cyl(V(0, 0, 0), .13, .09, STEEL, 9, 0, 12); for i in 3: var t := i * TAU / 3.; p.box(V(.06, cos(t) * .08, sin(t) * .08), V(.05, .05, .05), DARK, 9, 0.)
		_: return false
	return true
