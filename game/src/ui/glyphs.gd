extends RefCounted

# A single 32-unit drawing grid keeps icons legible at both toolbar and HUD sizes.
const PATHS = {
	"Schemes":"M2 5Q15 11 30 5L29 17Q26 26 16 30Q6 26 3 17Z M6 12Q8 19 14 17Q13 12 6 12Z M26 12Q24 19 18 17Q19 12 26 12Z M10 21Q16 28 22 21Q16 23 10 21Z",
	"Cart":"M1 4h6l3 5h20l-4 12H8L5 7H1z M11 12v3h15v-3z M9 26a4 4 0 1 0 8 0 4 4 0 1 0-8 0 M20 26a4 4 0 1 0 8 0 4 4 0 1 0-8 0",
	"Mill":"M13 18h6l5 12H8z M15 14L4 7l4-5 8 10 7-11 5 4-10 9 11 7-4 5-9-10-7 11-5-4z",
	"Bakery":"M2 19Q3 10 9 8l5 10 2-1-4-10q4-2 7-1l4 10 2-1-3-8q9 2 9 13l-2 6H5z",
	"Warehouse":"M1 12L16 2l15 10v17H1zM6 14v15h20V14zM8 16h7v5H8zM17 16h7v5h-7zM8 23h7v5H8zM17 23h7v5h-7z",
	"Quarry":"M1 22l6-11 9 2 5 10-6 6H5z M10 8l5-6 9 3 6 10-8 4-4-9z M25 20l5-2 2 8-8 3-4-2z",
	"Workshop":"M4 6l12-4 3 6-5 2 8 17-4 2-8-17-5 2z M22 8h7v4h-7z M21 14h9v12h-6z",
	"Watch":"M4 4l12-3 12 3v12q0 8-12 15Q4 24 4 16z M8 8v7q0 6 8 11 8-5 8-11V8l-8-3z M16 9l2 4 4 1-3 3v4l-3-2-3 2v-4l-3-3 4-1z",
	"School":"M1 5l15 4 15-4v20l-15 4-15-4z M4 8v14l10 3V11z M18 11v14l10-3V8z",
	"Chapel":"M15 0h2v3h3v2h-3v4l4 4v5l8 5v6H3v-6l8-5v-5l4-4V5h-3V3h3z M14 14v4h4v-4z M13 22v7h6v-7z",
	"Garrison":"M1 10l5-8 5 8v3h10v-3l5-8 5 8v19H1z M4 13v5h4v-5z M24 13v5h4v-5z M12 22v7h8v-7a4 4 0 0 0-8 0",
	"Cathedral":"M1 11l4-10 4 10v5l5-6V6h-3V4h3V1h4v3h3v2h-3v4l5 6v-5l4-10 4 10v19H1z M13 21v9h6v-9l-3-3z M4 14v5h2v-5z M26 14v5h2v-5z",
	"Hall":"M1 10L16 1l15 9v2H1z M4 14h4v12H4z M11 14h4v12h-4z M18 14h4v12h-4z M25 14h4v12h-4z M1 27h30v3H1z",
	"Palace":"M1 13l4-8 4 8v3h1V9l6-9 6 9v7h1v-3l4-8 4 8v17H1z M14 10v6h4v-6z M13 23v7h6v-7l-3-3z M4 17v4h3v-4z M25 17v4h3v-4z",
	"Road": "M11 3h10l9 26H2z M14 4l-1 6h1.7L15 4z M17 4l.3 6H19l-1-6z M13 13l-2 12h3l.6-12z M17.4 13l.6 12h3l-2-12z",
	"Bridge": "M1 8h3v3h6V8h3v3h6V8h3v3h6V8h3v7H1z M1 16h30v10h-4a4 6 0 0 0-8 0h-6a4 6 0 0 0-8 0H1z M1 28q4-2 8 0t8 0t8 0t6 0v2H1z",
	"House": "M1 14L16 2l8 6V5h4v7l3 2-2 3-13-10L3 17z M5 17l11-8 11 8v12h-8V18h-6v11H5z M7 18v5h3v-5z M22 18v5h3v-5z",
	"Farm": "M1 16l12-6 12 6v3L13 14 1 19z M3 20l10-4 10 4v9H3z M9 22v7h8v-7z M21 9l5-6 5 6z M22 10h8v19h-5V15l-3-2z M5 9V4h3v5z",
	"Well": "M1 11l15-9 15 9v2H1z M5 14h3v7H5z M24 14h3v7h-3z M15 14h2v3h3l-1 4h-6l-1-4h3z M3 22h26v3H3z M5 26h22v4H5z",
	"Market": "M5 4h22l4 9q-3 6-7 0-4 6-8 0-4 6-8 0-4 6-7 0z M10 6l-2 6h3l1-6z M20 6l1 6h3l-2-6z M4 18h3v8h6v-8h14v11H4z M16 20v4h8v-4z",
	"Granary": "M2 12L16 2l14 10H2z M4 14h24v13H4z M12 17v10h8V17z M6 16v4h3v-4z M23 16v4h3v-4z M2 28h28v2H2z",
	"Timber": "M11 1l8 11h-4l6 8h-4l6 7H1l5-7H2l6-8H4z M10 28h4v3h-4z M23 6l7 10h-3l5 8h-9l-3-3h4l-4-6h2l-3-4z",
	"Remove": "M3 9l6-6 4 2-2 2 3 3-4 4-3-3-2 2z M12 16l5-5 13 14-5 5z M19 7l4-4 6 6-5 5z M3 25l9-8 4 5-9 8z",
	"Inspect": "M13 2a11 11 0 1 0 6 20l8 9 4-4-9-8A11 11 0 0 0 13 2 M13 6a7 7 0 1 0 0 14A7 7 0 1 0 13 6",
	"cash":"M3 8a13 6 0 1 0 26 0A13 6 0 1 0 3 8 M8 8a8 3 0 1 0 16 0A8 3 0 1 0 8 8 M3 12q13 9 26 0v4q-13 9-26 0z M3 18q13 9 26 0v4q-13 9-26 0z M3 24q13 9 26 0v3q-13 8-26 0z",
	"grain":"M16 1Q9 8 16 12Q23 8 16 1M5 6Q5 15 14 16Q14 8 5 6M27 6Q27 15 18 16Q18 8 27 6M5 14Q5 23 14 24Q14 16 5 14M27 14Q27 23 18 24Q18 16 27 14M6 22Q7 30 14 30Q14 24 6 22M26 22Q25 30 18 30Q18 24 26 22M15 13h2v18h-2z",
	"people":"M16 2a5 5 0 1 0 0 10 5 5 0 0 0 0-10 M6 8a3.5 3.5 0 1 0 0 7 3.5 3.5 0 1 0 0-7 M26 8a3.5 3.5 0 1 0 0 7 3.5 3.5 0 1 0 0-7 M16 14Q8 14 9 29H23Q24 14 16 14M8 17Q0 15 1 27H7zM24 17Q32 15 31 27H25z",
	"Clan":"M2 9l8 6 6-11 6 11 8-6-4 14H6z M6 24h20v4H6z M16 13l-2 4 2 4 2-4z",
	"Build":"M2 5h4v4h3V5h4v8h6V5h4v4h3V5h4v9h-2v14h-9v-6a3 3 0 1 0-6 0v6H4V14H2z M7 16h3v5H7z M22 16h3v5h-3z",
	"World":"M1 7l9-4v22l-9 4zM12 3l8 4v22l-8-4zM22 7l9-4v22l-9 4z",
	"save":"M3 3h21l5 5v21H3z M8 4v10h14V4z M8 18v10h16V18z M16 5h4v7h-4z",
	"load":"M2 7h10l4 4h13v3H6L2 26z M8 16h23l-5 12H4z",
	"next":"M4 5l13 11L4 27zM17 5l13 11-13 11z",
	"star":"M16 0l3 11 10-8-8 11 11 2-11 3 8 10-11-8-2 11-3-11-10 8 8-11-11-2 11-3L3 3l11 8z",
	"feather":"M2 30L23 7 9 20Q11 3 30 2L27 12 19 15 25 15 19 21 9 24 4 31z",
	"stag":"M16 12L12 14 6 12 9 17 12 18 13 23 16 30 19 23 20 18 23 17 26 12 20 14z M12 17l3 1v2z M20 17l-3 1v2z M14 13Q3 10 5 1L7 6 9 2 9 8 12 10 11 5 15 10z M18 13Q29 10 27 1L25 6 23 2 23 8 20 10 21 5 17 10z",
	"eagle":"M16 4l-4 1-2 3 4-1-1 6-4-6L1 2l2 7 5 3-6-1 3 5 6 1-6 1 4 3 5-2-2 5-4 3 6-1 2 4 2-4 6 1-4-3-2-5 5 2 4-3-6-1 6-1 3-5-6 1 5-3 2-7-8 5-4 6-1-7z",
	"oak":"M12 30l2-7-5-5-4 2-4-3 3-4-2-3 5-1 1-4 4 1 4-5 4 5 4-1 1 4 5 1-2 3 3 4-4 3-4-2-5 5 2 7-4-2z M9 11l1 6 5 3 1-9 1 9 5-3 1-6-3 5-2 1-2-10-2 10-2-1z"
}
static var cache = {}

static func get_icon(id, dark = false):
	var key = id + str(dark)
	if not cache.has(key):
		var stops = ["fff1c8","ebc17d","a77540"] if not dark else ["513020","321f18","241716"]
		var svg = '<svg width="128" height="128" viewBox="0 0 32 32" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="#%s"/><stop offset="0.5" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs><path fill-rule="evenodd" fill="url(#g)" d="%s"/></svg>' % [stops[0], stops[1], stops[2], PATHS[id]]
		var image = Image.new()
		image.load_svg_from_string(svg)
		image.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]
