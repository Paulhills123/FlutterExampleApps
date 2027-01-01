class_name Weather extends Node3D
# The real sky of Nsukka: sun and moon where they truly stand for the clock, and clouds, rain, thunder and harmattan dust from Open-Meteo.
# The player can also choose an hour or a kind of weather. Without internet the time still follows the clock.
const LAT := 6.86; const LON := 7.41 # the campus. Only this point is ever sent, never where the player is.
var sky_url := "https://api.open-meteo.com/v1/forecast?latitude=6.86&longitude=7.41&current=temperature_2m,weather_code,cloud_cover,precipitation,wind_speed_10m,is_day"
var dust_url := "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=6.86&longitude=7.41&current=dust"
const HOURS := [8., 12.6, 17.7, 21.5] # Morning, Noon, Evening, Night
const KINDS := {"Sunny": [.12, 0., 0., 0.], "Cloudy": [.9, 0., 0., 0.], "Rain": [1., .65, 0., 0.], "Storm": [1., 1., 0., 1.], "Harmattan": [.15, 0., .8, 0.]} # cloud, rain, haze, thunder
# How the sky looks at each height of the sun, in degrees: sky above, sky at the horizon, sun colour, sun strength, light from the sky, light from the ground
const LOOKS := [
	[-14., 0x0d1d4a, 0x2c4272, 0xff8a45, 0., Color(.24, .30, .47), Color(.13, .15, .21)],
	[-6., 0x20387a, 0x9a6a78, 0xff8a45, 0., Color(.31, .33, .47), Color(.20, .17, .19)],
	[0., 0x3f69b0, 0xf39a5c, 0xff7a32, .75, Color(.31, .31, .42), Color(.23, .16, .12)],
	[9., 0x4579c4, 0xf7c283, 0xff9c48, 1.25, Color(.34, .36, .47), Color(.28, .19, .13)],
	[28., 0x2f7fd4, 0xbfdcec, 0xffe6bf, 1.15, Color(.33, .41, .53), Color(.27, .20, .14)],
	[60., 0x2475d6, 0xb4d8ee, 0xfff4e0, 1.18, Color(.33, .42, .54), Color(.28, .22, .16)]]
var g: Node; var hour := -1.; var kind := "" # -1 and "": follow Nsukka
var cloud := .3; var rain := 0.; var haze := 0.; var storm := 0.; var wet := 0. # what is seen now
var real := {}; var tried := -1e9; var failed := ""; var rest := 60.; var dust := 0.; var ask_sky: HTTPRequest; var ask_dust: HTTPRequest
var up := 45.; var last_light := Vector3.ZERO; var since := 9.; var seen := [9., 9., 9., 9., 9., 9.]; var mirror := -1; var mirror_at := 0.
var flash := 0.; var next_flash := 6.; var boom := -1.; var drops: MultiMeshInstance3D; var noise: AudioStreamPlayer; var thunder: AudioStreamPlayer

func _init(game: Node):
	g = game; ask_sky = asker(got_sky); ask_dust = asker(got_dust)
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: s.set_uv(Vector2(q[0] * .5 + .5, q[1])); s.add_vertex(Vector3(q[0], q[1], 0))
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = s.commit(); m.instance_count = 1500; var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 1500: m.set_instance_transform(i, Transform3D.IDENTITY); m.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	drops = MultiMeshInstance3D.new(); drops.multimesh = m; var k := ShaderMaterial.new(); k.shader = load("res://shaders/rain.gdshader"); drops.material_override = k; drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); drops.visible = false; add_child(drops)
	noise = AudioStreamPlayer.new(); noise.stream = load("res://sound/rain.wav"); noise.volume_db = -60.; add_child(noise); thunder = AudioStreamPlayer.new(); thunder.stream = load("res://sound/thunder.wav"); add_child(thunder)
func asker(f: Callable) -> HTTPRequest: var h := HTTPRequest.new(); h.use_threads = true; h.timeout = 20.; h.body_size_limit = 65536; h.request_completed.connect(f); add_child(h); return h

func begin():
	hour = float(g.cfg.get_value("s", "hour", -1.)); kind = str(g.cfg.get_value("s", "weather", "")); if kind != "" and not KINDS.has(kind): kind = ""
	var old = g.cfg.get_value("s", "real", {}); if old is Dictionary and old.get("at") is float and absf(unix() - old.at) < 7200.: real = old; dust = num(real, "dust")
	ask(); snap()
func snap(): var a := aim(); cloud = a[0]; rain = a[1]; haze = a[2]; storm = a[3]; wet = 1. if rain > .05 else 0.; since = 9.; last_light = Vector3.ZERO; seen.fill(9.); mirror = -1; show_sky() # no slow change
func choose_hour(h: float): hour = h; g.cfg.set_value("s", "hour", h); snap()
func choose_kind(k: String): kind = k; g.cfg.set_value("s", "weather", k); ask(); snap()

# ---------- the clock, the sun and the moon
func unix() -> float: return Time.get_unix_time_from_system()
func moment() -> float: # world time of what is shown. Nsukka is always one hour ahead of world time.
	var t := unix(); return t if hour < 0. else floorf((t + 3600.) / 86400.) * 86400. - 3600. + hour * 3600.
func local_hour() -> float: return fposmod(moment() + 3600., 86400.) / 3600.
func clock_text() -> String: var m := int(local_hour() * 60.); return "%d:%02d %s" % [(m / 60 + 11) % 12 + 1, m % 60, "am" if m < 720 else "pm"]
static func in_sky(lon: float, lat: float, n: float) -> Vector3: # from a place among the stars to a direction over Nsukka. x east, y up, -z north
	var e := deg_to_rad(23.439); var l := deg_to_rad(lon); var b := deg_to_rad(lat); var y := sin(l) * cos(e) * cos(b) - sin(b) * sin(e); var dec := asin(sin(b) * cos(e) + cos(b) * sin(e) * sin(l))
	var ha := deg_to_rad(fposmod(280.46062 + 360.98564737 * n + LON, 360.)) - atan2(y, cos(l) * cos(b)); var p := deg_to_rad(LAT)
	return Vector3(-cos(dec) * sin(ha), sin(p) * sin(dec) + cos(p) * cos(dec) * cos(ha), -(sin(dec) * cos(p) - cos(dec) * cos(ha) * sin(p)))
static func sun_at(t: float) -> Vector3: var n := t / 86400. - 10957.5; var a := deg_to_rad(357.528 + .9856003 * n); return in_sky(280.46 + .9856474 * n + 1.915 * sin(a) + .02 * sin(2. * a), 0., n)
static func moon_at(t: float) -> Vector3: var n := t / 86400. - 10957.5; return in_sky(218.316 + 13.176396 * n + 6.289 * sin(deg_to_rad(134.963 + 13.064993 * n)), 5.128 * sin(deg_to_rad(93.272 + 13.22935 * n)), n)

# ---------- the real weather
func ask():
	if kind != "" or not is_inside_tree() or unix() - tried < 30.: return
	tried = unix(); ask_sky.cancel_request(); ask_dust.cancel_request()
	if ask_sky.request(sky_url) != OK: failed = "No internet"
	ask_dust.request(dust_url)
static func read(ok: int, code: int, body: PackedByteArray) -> Dictionary:
	if ok != HTTPRequest.RESULT_SUCCESS or code != 200: return {}
	var j := JSON.new(); if j.parse(body.get_string_from_utf8()) != OK or not j.data is Dictionary: return {}
	var c = j.data.get("current"); return c if c is Dictionary else {}
static func num(c: Dictionary, k: String, other := 0.) -> float: var v = c.get(k); return float(v) if v is float or v is int else other
func got_sky(ok: int, code: int, _h: PackedStringArray, body: PackedByteArray):
	var c := read(ok, code, body); if not c.get("weather_code") is float: failed = "No internet" if ok != HTTPRequest.RESULT_SUCCESS else "The weather service is busy"; rest = 60. if ok != HTTPRequest.RESULT_SUCCESS else 1800.; return # do not keep asking a service that said no
	var first := real.is_empty(); failed = ""; real = {at = unix(), code = int(c.weather_code), cloud = clampf(num(c, "cloud_cover", 30.) / 100., 0., 1.), mm = num(c, "precipitation"), warm = num(c, "temperature_2m", 28.), wind = num(c, "wind_speed_10m"), dust = dust}
	g.cfg.set_value("s", "real", real); if first: snap()
func got_dust(ok: int, code: int, _h: PackedStringArray, body: PackedByteArray): var c := read(ok, code, body); if c.get("dust") is float: dust = c.dust; if not real.is_empty(): real.dust = dust
static func strength(code: int) -> float: # how hard it rains, from the weather number
	match code:
		51, 53, 56: return .22
		55, 57, 61, 66, 80: return .4
		63, 81: return .65
		95: return .8
		65, 67, 82, 96, 99: return 1.
	return 0.
func fresh() -> bool: return not real.is_empty() and absf(unix() - real.at) < 7200.
func aim() -> Array: # cloud, rain, haze, thunder to move towards
	if kind != "": return KINDS[kind]
	if not fresh(): return [.3, 0., 0., 0.]
	var r := strength(real.code); var fog := .75 if real.code in [45, 48] else 0.; return [maxf(real.cloud, .85 if r > 0. else 0.), r, maxf(fog, smoothstep(60., 600., real.dust) * .9), 1. if real.code >= 95 else 0.]
func words() -> String:
	if kind != "": return "Clear" if kind == "Sunny" and up < -1. else kind
	if not fresh(): return ""
	var c: int = real.code; if c >= 95: return "Thunderstorm"
	if strength(c) > 0.: return "Drizzle" if c < 58 else "Heavy rain" if strength(c) > .9 else "Rain"
	if c in [45, 48]: return "Fog"
	if real.dust > 200.: return "Harmattan haze"
	return "Cloudy" if real.cloud > .8 else "Some clouds" if real.cloud > .35 else "Clear" if up < -1. else "Sunny"
func line() -> String: # under the round map
	var s := clock_text(); if words() != "": s += "  " + words()
	return s + ("  %d°" % roundi(real.warm) if kind == "" and hour < 0. and fresh() else "")
func report() -> String: # in the menu
	var s := "Nsukka time, %s. " % clock_text() if hour < 0. else "Time chosen by you. "
	if kind != "": return s + "Weather chosen by you."
	if fresh(): return s + "%s, %d°, from Open-Meteo %d min ago." % [words(), roundi(real.warm), roundi((unix() - real.at) / 60.)]
	return s + (failed + ", so the weather is not live." if failed != "" else "Getting the weather...")

# ---------- each picture
func busy() -> float: # how full the campus is at this hour, with fewer people out in the rain
	var h := local_hour(); return (.12 if h < 5. else .55 if h < 7.5 else 1. if h < 18.5 else .65 if h < 22. else .3) * (1. - .55 * clampf(rain * 2., 0., 1.))
func lights() -> bool: return up < 5. or rain > .35 or haze > .7
func _process(dt: float):
	if g.hud == null or g.hud.stage == 0: return
	var wait := 600. if fresh() and failed == "" else rest; if unix() - tried > wait: ask()
	var a := aim(); var s := minf(dt, .1) / 15.; cloud = move_toward(cloud, a[0], s); rain = move_toward(rain, a[1], s); haze = move_toward(haze, a[2], s); storm = a[3]
	wet = move_toward(wet, 1. if rain > .05 else 0., dt / (30. if rain > .05 else 420.)); thunderclap(dt); since += dt; if since > .5 or flash > 0.: since = 0.; show_sky()
	drops.visible = rain > .02 and g.hud.stage > 0 and not g.indoors; if drops.visible: drops.multimesh.visible_instance_count = int(1500. * (.25 + .75 * rain) * (.4 if g.level == 0 else .65 if g.level < 3 else 1.)); RenderingServer.global_shader_parameter_set("eye", g.cam.position)
	var on: bool = rain > .02 and g.playing and not g.hud.busy(); if on != noise.playing: noise.playing = on
	noise.volume_db = lerpf(-30., -9., sqrt(rain)) - (9. if g.indoors else 0.)
func thunderclap(dt: float): # one soft flash, never quick flicker, then the sound some seconds later
	flash = maxf(0., flash - dt * 2.2)
	if storm > 0. and rain > .3 and g.playing and not g.hud.busy(): next_flash -= dt; if next_flash < 0.: next_flash = randf_range(9., 28.); flash = 1.; boom = randf_range(.8, 5.)
	if boom > 0.: boom -= dt; if boom <= 0.: thunder.volume_db = randf_range(-14., -5.); thunder.pitch_scale = randf_range(.8, 1.1); thunder.play()
static func hexc(h: int) -> Color: return Color.hex((h << 8) | 255)
func put(k: String, v): RenderingServer.global_shader_parameter_set(k, v)
static func v3(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
func show_sky():
	var t := moment(); var sd := sun_at(t); var md := moon_at(t); up = rad_to_deg(asin(clampf(sd.y, -1., 1.))); var half := (1. - sd.dot(md)) * .5 # how much of the moon is lit
	var hr := local_hour(); g.time = 3 if up < -4. else 0 if hr < 11. else 1 if hr < 16. else 2; g.dim = lights()
	var i := 0; while i < LOOKS.size() - 2 and up > LOOKS[i + 1][0]: i += 1
	var A: Array = LOOKS[i]; var B: Array = LOOKS[i + 1]; var f := clampf((up - A[0]) / (B[0] - A[0]), 0., 1.)
	var high := hexc(A[1]).lerp(hexc(B[1]), f); var low := hexc(A[2]).lerp(hexc(B[2]), f); var sc := hexc(A[3]).lerp(hexc(B[3]), f); var e: float = lerpf(A[4], B[4], f); var au: Color = A[5].lerp(B[5], f); var ad: Color = A[6].lerp(B[6], f)
	var day := smoothstep(-8., 6., up); var dark := 1. - smoothstep(-6., 4., up); var thick := smoothstep(.45, 1., cloud)
	# clouds and rain take the blue and the sharp shadows away
	var grey := func(c: Color, k: float) -> Color: var l := c.get_luminance() * k; return Color(l * .97, l, l * 1.05)
	high = high.lerp(grey.call(high.lerp(low, .6), 1. - .38 * rain), thick * .92); low = low.lerp(grey.call(low, 1. - .3 * rain * day), thick * .85)
	var dust := Color(.80, .73, .62) * lerpf(.16, 1., day); dust.a = 1.; low = low.lerp(dust, haze * .85); high = high.lerp(dust, haze * .6)
	au = au.lerp(grey.call(au, lerpf(1.5, 1.12 - .35 * rain, day)), thick * .8); ad = ad * (1. - .25 * thick); if flash > 0.: au += Color(.5, .55, .7) * flash * .6
	# the sun by day, the moon by night
	var moon := up < -5.; var d := md if moon else sd; var strong := (.05 + .2 * half) * smoothstep(-5., -10., up) * smoothstep(0., .2, md.y) if moon else e * smoothstep(-1., 3., up)
	if moon: sc = Color(.62, .71, 1.)
	var bright := strong * (1. - .92 * thick) * (1. - .45 * haze); var L: Vector3 = d; L.y = maxf(L.y, .06); L = L.normalized()
	if L.distance_to(last_light) > .006: last_light = L; g.sun.look_at_from_position(L, Vector3.ZERO, Vector3.UP if absf(L.y) < .95 else Vector3.RIGHT) # small steps, so shadows do not swim
	g.sun.light_color = sc; g.sun.light_energy = bright; g.sun.shadow_opacity = lerpf(.92, .35, maxf(thick, haze * .6))
	var glow := sc * ((.12 + .3 * half) * dark if moon else smoothstep(-4., 2., up)) * (1. - .97 * thick) * (1. - .5 * haze)
	put("sky_high", v3(high)); put("sky_low", v3(low)); put("sky_glow", v3(glow)); put("sky_sun", d); put("sky_earth", v3(Color(.36, .27, .19).lerp(Color(.03, .03, .04), dark)))
	put("sky_mix", Vector3(smoothstep(-4., -13., up) * (1. - thick) * (1. - haze), cloud, flash)); put("wet", Vector3(wet, rain, 1. + minf(1.3, rain + storm * .5 + (float(real.get("wind", 0.)) / 40. if kind == "" and fresh() else 0.))))
	put("night", clampf(1. - smoothstep(-6., 4., up) + .25 * rain * day, 0., 1.)); put("amb_up", v3(au)); put("amb_down", v3(ad))
	if g.fx: g.fx.grade(up, thick, rain, haze)
	g.env.fog_light_color = low; g.env.ambient_light_color = Color(.62, .70, .95).lerp(Color(.66, .68, .70), day) * (1. - .2 * rain)
	var h: ShaderMaterial = g.hills.material_override; h.set_shader_parameter("low", low); h.set_shader_parameter("high", low.lerp(Color(.05, .07, .12).lerp(Color(.30, .42, .33), day), .62 * (1. - .7 * maxf(rain, haze))))
	var clear := (1. - .5 * rain) * (1. - .6 * haze); if absf(clear - g.clear) > .02: g.clear = clear; g.fog()
	# what windows and cars mirror is drawn again only when the light has really changed, because that is slow
	var now := int(roundf(up / 6.)) * 100 + int(cloud * 4.) * 10 + int(rain * 3.) + int(haze * 3.); if now != mirror and (mirror < 0 or Time.get_ticks_msec() - mirror_at > 20000.): mirror = now; mirror_at = Time.get_ticks_msec(); g.sky.set_shader_parameter("again", float(now))
