extends RefCounted
const COLORS=["214e6c","27604e","514474"]
static var cache={}
static func texture(k:int):
	if not cache.has(k):
		var mark=[
		'<circle cx="125" cy="92" r="46" fill="#ffb25d"/><path fill="#214e6c" d="M28 99q27 15 50 4t50 0t50 0t48 2v65H28Z"/><g fill="none" stroke="#fff3cd" stroke-width="7" stroke-linecap="round"><path d="M36 100q19 12 43 2t48 0t48 0t40 1M51 122q15 6 31-1t43 0t47 0t29 1M74 142q16-9 45-3t51 1"/></g><g stroke="#ffce6a" stroke-width="5"><path d="M125 23v14M80 40l7 11M170 40l-8 11M56 70l12 5M194 70l-12 5"/></g>',
		'<path fill="#bada77" d="M125 109Q68 93 72 47Q124 50 125 109M131 99Q126 32 187 33Q180 93 131 99"/><path fill="none" stroke="#29634e" stroke-width="4" d="M88 64L132 111L166 55"/><path d="M32 109Q80 78 189 146M60 128Q88 118 137 148M118 120Q170 84 217 98M159 129Q184 114 201 117" fill="none" stroke="#ffeac1" stroke-width="7" stroke-linecap="round"/>',
		'<circle cx="115" cy="82" r="51" fill="#ffe2a1"/><circle cx="136" cy="65" r="46" fill="#514474"/><path fill="#ffe6ae" d="M170 51l5 13 13 5-13 5-5 13-5-13-13-5 13-5ZM142 31l3 8 8 3-8 3-3 8-3-8-8-3 8-3Z"/><path d="M32 129Q75 152 119 129T215 117M67 151Q97 155 135 140T194 138" fill="none" stroke="#fff2d3" stroke-width="7" stroke-linecap="round"/>'
		][k]
		var src="""<svg xmlns="http://www.w3.org/2000/svg" width="250" height="182" viewBox="0 0 250 182"><defs><clipPath id="edge"><path d="M4 6Q43 -1 111 10T246 8L234 152Q193 145 134 160T4 161Z"/></clipPath><linearGradient id="shade"><stop stop-color="#120e22" stop-opacity=".4"/><stop offset=".22" stop-color="#fffbca" stop-opacity=".08"/><stop offset=".58" stop-color="#1f1826" stop-opacity=".2"/><stop offset=".85" stop-color="#ffffff" stop-opacity=".1"/><stop offset="1" stop-opacity=".18"/></linearGradient></defs><g clip-path="url(#edge)"><rect width="250" height="180" fill="#%s"/>%s<rect width="250" height="180" fill="url(#shade)"/><path d="M9 12Q43 6 111 17T239 16L228 145Q192 139 134 153T9 155Z" fill="none" stroke="#ffedbf" stroke-opacity=".65" stroke-width="2" stroke-dasharray="5 4"/><path d="M10 0V174" stroke="#ffe3ac" stroke-width="16"/></g><g fill="#5b4834" stroke="#e7aa5a" stroke-width="3"><circle cx="11" cy="17" r="5"/><circle cx="11" cy="149" r="5"/></g></svg>"""%[COLORS[k],mark]
		var image=Image.new()
		image.load_svg_from_string(src,1.2)
		image.generate_mipmaps()
		cache[k]=ImageTexture.create_from_image(image)
	return cache[k]
