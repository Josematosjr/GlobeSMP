class_name Badge
extends RefCounted
## The signs of places, homes, vehicles and goals: white discs with a bold picture in the middle, the same in the world,
## on the compass, at the edge of the screen and on the map. Each picture is a few shapes on a field of 24 by 24,
## N is the dark ink, A the sign's own colour. Every size comes from one texture, so a sign costs one quad to draw.

const INK := "#101c3c"
const SIZE := 160 ## pixels of a texture; the disc fills DISC of it, the rest is its shadow
const DISC := 0.8
const TAIL := 1.16 ## the point is drawn a little larger, so that it looks out from under the disc

## name -> [its colour, its shapes]. A new sign is a line here; `--selftest ui` draws them all.
const ART := {
	# yours
	"home": ["#f28a1c", '<path fill="N" d="M12 2.2 1.6 11.4a1 1 0 0 0 .7 1.8H4.6V20a1.6 1.6 0 0 0 1.6 1.6H17.8A1.6 1.6 0 0 0 19.4 20V13.2h2.3a1 1 0 0 0 .7-1.8Z"/><path fill="A" d="M9.4 21.6v-6a2.6 2.6 0 0 1 5.2 0v6Z"/>'],
	"wren": ["#2f86f0", '<path fill="N" d="M12 1.6c1.7 2.2 2.5 4.8 2.7 7.6l7 6.6v3.4l-7-2.2-1 3.6h-3.4l-1-3.6-7 2.2v-3.4l7-6.6c.2-2.8 1-5.4 2.7-7.6Z"/><path fill="A" d="M12 6c1 1.4 1.3 2.9 1.3 4.6h-2.6C10.7 8.9 11 7.4 12 6Z"/>'],
	"heron": ["#2f86f0", '<path fill="N" d="M12 1.4c1.9 1.7 2.7 4 2.8 6.6l2.5 2V7.4h2.2v4.4l3.1 2.5v3.9l-7.6-1.7-.6 2.5 2 1.7v1.5l-4.4-.7-4.4.7v-1.5l2-1.7-.6-2.5-7.6 1.7v-3.9l3.1-2.5V7.4h2.2V10l2.5-2c.1-2.6.9-4.9 2.8-6.6Z"/><path fill="A" d="M12 5c.9 1.2 1.3 2.6 1.3 4.4h-2.6C10.7 7.6 11.1 6.2 12 5Z"/>'],
	"pelican": ["#2f86f0", '<path fill="N" d="M9.6 2h4.8l2.2 3.4V8.6h6v5.4l-6 1.2v3l2.2 1.6v2.2H5.2v-2.2l2.2-1.6v-3l-6-1.2V8.6h6V5.4Z"/><path fill="A" d="M10.4 4.2h3.2l1 1.9v1.7H9.4V6.1ZM9.6 11h4.8v6H9.6Z"/>'],
	"rover": ["#2f86f0", '<path fill="N" d="M6.6 4.4h8.2a2 2 0 0 1 1.7 1L19 9.6l2.6.9a1.6 1.6 0 0 1 1 1.5v4.4H1.4V11a1.6 1.6 0 0 1 1.6-1.6h1.6V6.4a2 2 0 0 1 2-2Z"/><path fill="A" d="M7.2 6.6h3.2v3.2H7.2ZM12.4 6.6h2.1l1.9 3.2h-4Z"/><g fill="N" stroke="#fff" stroke-width="1.5"><circle cx="6.8" cy="17.2" r="3.6"/><circle cx="17.2" cy="17.2" r="3.6"/></g>'],
	"hover": ["#2f86f0", '<path fill="N" d="M8.4 4.6h5.2c3 0 5 1.9 6.2 4.6l2.4 1c.7.3 1 .8 1 1.5 0 2.2-1.7 3.7-4 3.7H4.8c-2.3 0-4-1.5-4-3.7V9.6C.8 6.6 4 4.6 8.4 4.6Z"/><path fill="A" d="M11 6.8h2.4c1.7 0 2.9.8 3.8 2.6H11Z"/><path stroke="A" stroke-width="2.2" stroke-linecap="round" fill="none" d="M4 18.6h5M12 18.6h8M7.6 22h8"/>'],
	"boat": ["#2f86f0", '<path fill="N" d="M10.6 1.6h2.2v2.8h3.4l1.6 5 4 1.6-3 7.2c-1.6 0-2.4-1.2-3.4-1.2-1.3 0-1.8 1.4-3.4 1.4s-2.1-1.4-3.4-1.4c-1 0-1.8 1.2-3.4 1.2L2.2 11l4-1.6 1.6-5h2.8Z"/><path fill="A" d="M9.2 6.2h5.6l.8 2.6L12 7.6l-3.6 1.2Z"/><path stroke="A" stroke-width="2.2" stroke-linecap="round" fill="none" d="M2.4 21.6c2.4 0 2.4-1.2 4.8-1.2s2.4 1.2 4.8 1.2 2.4-1.2 4.8-1.2 2.4 1.2 4.8 1.2"/>'],
	"sub": ["#2f86f0", '<path fill="N" d="M10.4 2.6h5.2v2.2h-2.4v3h.8c4.6 0 8.6 2.4 8.6 5.9s-4 5.9-8.6 5.9H9.6c-2 0-3.7-.7-5-1.9l-3.4 1.7V8.4l3.4 1.5c1.3-1.3 3-2.1 5-2.1h.8Z"/><circle cx="16.6" cy="13.4" r="2.9" fill="A" stroke="#fff" stroke-width="1.4"/><circle cx="9.4" cy="13.4" r="1.5" fill="#fff"/>'],
	"taxi": ["#e59a00", '<path fill="A" d="M9.2 2.4h5.6v3H9.2Z"/><path fill="N" d="M7.2 5.6h9.6a2 2 0 0 1 1.9 1.3l1.5 4.1a2.6 2.6 0 0 1 1.8 2.5v7.1h-4v-2H6v2H2v-7.1A2.6 2.6 0 0 1 3.8 11l1.5-4.1a2 2 0 0 1 1.9-1.3Z"/><path fill="#fff" d="M7.8 7.7h8.4l1.2 3.3H6.6Z"/><path fill="A" d="M4.4 13.4h3.4v2.2H4.4ZM16.2 13.4h3.4v2.2h-3.4Z"/>'],
	# people
	"friend": ["#1fa971", '<circle cx="12" cy="7.2" r="4.9" fill="N"/><path fill="N" d="M2.8 21.4c0-4.8 3.9-8 9.2-8s9.2 3.2 9.2 8Z"/><path fill="A" d="M12 20.8c-3.2-2-4-3.4-4-4.6 0-2.2 2.9-2.7 4-.8 1.1-1.9 4-1.4 4 .8 0 1.2-.8 2.6-4 4.6Z"/>'],
	"person": ["#6b7fa8", '<circle cx="12" cy="7.2" r="4.9" fill="N"/><path fill="N" d="M2.8 21.4c0-4.8 3.9-8 9.2-8s9.2 3.2 9.2 8Z"/>'],
	# goals
	"goal": ["#f28a1c", '<path fill="N" d="M12 1.2 22.8 12 12 22.8 1.2 12Z"/><path fill="A" d="M12 6.8 17.2 12 12 17.2 6.8 12Z"/>'],
	"spot": ["#6b7fa8", '<path fill="N" d="M12 1.4c4.6 0 8 3.4 8 7.7 0 5-4.6 9.3-8 13.5C8.6 18.4 4 14.1 4 9.1c0-4.3 3.4-7.7 8-7.7Z"/><circle cx="12" cy="9.2" r="3.2" fill="#fff"/>'],
	"pad": ["#f28a1c", '<path fill="none" stroke="A" stroke-width="2.4" d="M1.8 7V1.8H7M17 1.8h5.2V7M22.2 17v5.2H17M7 22.2H1.8V17"/><path fill="N" d="M6 5h3.600v5.2h4.800V5H18v14h-3.600v-5.400H9.600V19H6Z"/>'],
	"flag": ["#e0453a", '<path fill="N" d="M4 1.6h2.8v20.8H4Z"/><path fill="A" d="M8 3h12.6l-3.4 4.7 3.4 4.7H8Z"/>'],
	"race": ["#12a5b8", '<path fill="N" d="M3 1.6h2.6v20.8H3Z"/><path fill="N" d="M7 3h15v11.4H7Z"/><path fill="#fff" d="M10.8 4.6h3.6v2.9h-3.6ZM18 4.6h2.4v2.9H18ZM8.6 7.5h2.2v3H8.6ZM14.4 7.5H18v3h-3.6ZM10.8 10.5h3.6v2.4h-3.6ZM18 10.5h2.4v2.4H18Z"/>'],
	"box": ["#c9772c", '<path fill="N" d="M12 1.4 21.6 6v12L12 22.6 2.4 18V6Z"/><path fill="none" stroke="#fff" stroke-width="1.5" stroke-linejoin="round" d="M3 6.6 12 11l9-4.4M12 11v11"/><path fill="A" d="M7.2 3.9 16.6 8.5v4.4l2.4-1.2V7.5L9.4 2.8Z"/>'],
	"wind": ["#18a99a", '<g fill="none" stroke-linecap="round" stroke-width="3"><path stroke="N" d="M2.4 8.6h11.2a3 3 0 1 0-3-3"/><path stroke="A" d="M2.4 13h16a3 3 0 1 1-3 3"/><path stroke="N" d="M2.4 17.6h7a2.4 2.4 0 1 1-2.4 2.4"/></g>'],
	"sos": ["#e0453a", '<path fill="N" d="M12 9.4a3 3 0 0 1 3 3L16.6 22H7.4L9 12.4a3 3 0 0 1 3-3Z"/><g fill="none" stroke="A" stroke-width="2.6" stroke-linecap="round"><path d="M7.4 8.4a6.4 6.4 0 0 1 9.2 0M3.6 5.2a11.6 11.6 0 0 1 16.8 0"/></g>'],
	"quest": ["#e59a00", '<path fill="N" d="M4 2h13.4A2.6 2.6 0 0 1 20 4.6V22H6.6A2.6 2.6 0 0 1 4 19.4Z"/><path fill="A" d="M10.6 5h3v8h-3Z"/><circle cx="12.1" cy="16.8" r="1.9" fill="A"/>'],
	# worlds
	"earth": ["#2a8fe0", '<circle cx="12" cy="12" r="11" fill="A"/><path fill="N" d="M3 5.6C4.8 3.1 7.6 1.5 10.8 1.1l2.4 2-1.2 2.2-2.6.8.6 2.2-3 1.6-.4 2.2-2.8.4-2.4-2.2C1.5 8.7 2.1 7 3 5.6ZM7.6 13.2l4.4.8 2.2 2.4-2.2 3-.8 3.5c-2-.1-3.2-.6-4.2-1.3l.8-3.8-1.8-2.4ZM15.8 7.4l3.2-3.2c2.4 2.1 3.9 4.7 4 7.8-.1 1.9-.6 3.5-1.4 4.9l-2.4-.9-.6-3.2-2.8-1.6Z"/>'],
	"planet": ["#8b5cf6", '<circle cx="12" cy="12" r="7.4" fill="N"/><path fill="none" stroke="#fff" stroke-width="4.8" d="M4.6 15.2C9 17 16.4 14.8 20 9.6"/><path fill="none" stroke="A" stroke-width="2.5" stroke-linecap="round" d="M5.6 8.8C2.6 11 .8 13.3 1.5 14.8c1.3 2.5 7.3 1.7 13-1.3s9-7 7.9-9.2c-.6-1.2-2.7-1.4-5.4-.8"/>'],
	"cloud": ["#2aa9d8", '<path fill="N" d="M7 17.6a5 5 0 0 1-.6-10A6.6 6.6 0 0 1 18.8 8.8a4.5 4.5 0 0 1-.6 8.8Z"/><path fill="none" stroke="A" stroke-width="2.4" stroke-linecap="round" d="M5.4 21.2h7M15.6 21.2h3"/>'],
	"moon": ["#7d8bb0", '<circle cx="12" cy="12" r="10.4" fill="N"/><g fill="#fff"><circle cx="8.6" cy="8.6" r="2.8"/><circle cx="15.8" cy="13.6" r="2.2"/><circle cx="9.4" cy="16.6" r="1.6"/><circle cx="15.2" cy="6.8" r="1.2"/></g>'],
	"station": ["#f28a1c", '<path fill="none" stroke="N" stroke-width="2.2" d="M4.6 4.6 19.4 19.4M19.4 4.6 4.6 19.4"/><circle cx="12" cy="12" r="9.4" fill="none" stroke="N" stroke-width="3.4"/><circle cx="12" cy="12" r="4" fill="A" stroke="#fff" stroke-width="1.4"/>'],
	"belt": ["#9a7b5c", '<path fill="N" d="M3.4 4.6 8 2l5 2.2.6 5-4 3.8-5.2-.8L2 8.6Z"/><path fill="A" d="M16.4 3.6l4 .6 1.6 3.4-2.8 2.8-3.6-1.6Z"/><path fill="N" d="M12.6 13.8l5-1.6 4.4 3.2-1 5-5 1.8-4-3.2Z"/><path fill="A" d="M4.6 15.4l3.8-.4 1.8 3-2 3.2-3.8-.6-1.2-2.8Z"/>'],
	# places people built
	"city": ["#e07a1c", '<path fill="N" d="M8.2 1.6h7.6V22H8.2Z"/><path fill="N" d="M1.6 9.6h5.2V22H1.6ZM17.2 6.8h5.2V22h-5.2Z"/><path fill="A" d="M10.2 4.2h3.6v2.2h-3.6ZM10.2 8.4h3.6v2.2h-3.6ZM10.2 12.6h3.6v2.2h-3.6ZM3 12h2.4v2H3ZM3 16h2.4v2H3ZM18.6 9.4H21v2h-2.4ZM18.6 13.4H21v2h-2.4Z"/>'],
	"town": ["#e07a1c", '<path fill="A" d="M16 4.8 9.8 10v11.6h12.6V10Z"/><path fill="N" d="M8.4 6.8.8 13.2a.8.8 0 0 0 .5 1.4H2.6v7H14.2v-7h1.3a.8.8 0 0 0 .5-1.4Z" stroke="#fff" stroke-width="1.3"/><path fill="#fff" d="M6.8 16h3.2v5.6H6.8Z"/>'],
	"ruin": ["#8a6bd6", '<path fill="N" d="M12 1.4 22 6.8V9H2V6.8ZM1.6 19.2h20.8V22H1.6ZM3.6 10.2h3.4v8H3.6ZM17 10.2h3.4v8H17Z"/><path fill="A" d="M10.3 10.2h3.4v3l-1.2 1 1.2 1.2v2.8h-3.4Z"/>'],
	"monument": ["#8a6bd6", '<path fill="N" d="M12 1.2 15 5l1.2 12.6H7.8L9 5Z"/><path fill="A" d="M10.8 7.6h2.4v6h-2.4Z"/><path fill="N" d="M3.8 18.8h16.4V22H3.8Z"/>'],
	"works": ["#4a7fd0", '<path fill="N" d="M2 21.6V12l5.6-3.6V12l5.6-3.6V12L15 10.8V2.4h5L22 21.6Z"/><path fill="A" d="M4.6 15h3v3h-3ZM10 15h3v3h-3ZM15.4 15h3v3h-3Z"/>'],
	"science": ["#12a5b8", '<path fill="N" d="M8 1.6h8v2.8h-1.3v4.8l6.3 9.6a2.2 2.2 0 0 1-1.9 3.4H4.9A2.2 2.2 0 0 1 3 18.8l6.3-9.6V4.4H8Z"/><path fill="A" d="M8.6 14.2h6.8l3.2 5H5.4Z"/>'],
	"mine": ["#c9772c", '<path fill="N" d="M3 5.6C9.6.8 18.2 2 22.6 9.6c-3-2.6-5.6-3.7-8.2-4L5 21.8l-3-1.8 9.4-14.6C8.6 4.9 5.9 5 3 5.6Z"/><path fill="A" d="M17.4 13.2l4.2 3.2-1 4.2-5 1-2.6-4Z"/>'],
	"wreck": ["#e0453a", '<path fill="N" d="M2 10.6 9.6 3l2.6 3.8-1.4 2.6 4 1.2-.6 3.2 7.8 4.6L20 22H7.2Z"/><path fill="A" d="M14.8 2.2l3 1.2-1.2 3.4-3-1ZM19 8.2l3.2.6-.8 3.6-3.4-1Z"/>'],
	# nature
	"nature": ["#2f9e4f", '<path fill="N" d="M10.6 17h2.8v5.4h-2.8Z"/><path fill="A" d="M12 1.2 18 9h-2.6l5 7.8H3.6L8.6 9H6Z"/>'],
	"peak": ["#2f9e4f", '<path fill="A" d="M16.2 7.4 23.4 21H9Z"/><path fill="N" d="M8.8 3 18.4 21H.6Z"/><path fill="#fff" d="M8.8 5.8l2.9 5.4-1.7 1-1.3-1.2-1.4 1.4-1.3-1.2Z"/>'],
	"volcano": ["#e0453a", '<path fill="N" d="M8 9.6h8L22.8 22H1.2Z"/><path fill="A" d="M9 9.6h6l1.2 4.6-2.3-1-1.5 4.6-1.9-4-2.3 1ZM12 .8c2.6 2 3 3.4 3 4.6a3 3 0 0 1-6 0c0-1.2.4-2.6 3-4.6Z"/>'],
	"cave": ["#8a5a34", '<path fill="N" d="M1.4 21.6C1.4 9.4 5 2.6 12 2.6s10.6 6.8 10.6 19Z"/><path fill="#fff" d="M6.6 21.6c0-7 1.8-10.8 5.4-10.8s5.4 3.8 5.4 10.8Z"/><path fill="A" d="M9.2 11.2h2l-1 4.2ZM12.8 11h2l-1 3.2ZM8.6 21.6h6.8L13.6 18h-2.8Z"/>'],
	"crater": ["#9a7b5c", '<path fill="N" d="M1 12.6c0-3.4 5-5.6 11-5.6s11 2.2 11 5.6L20.6 20H3.4Z"/><ellipse cx="12" cy="12.4" rx="8" ry="3.2" fill="A" stroke="#fff" stroke-width="1.3"/>'],
	"water": ["#1e86dd", '<path fill="N" d="M12 1.2c4.2 5 7 8.7 7 13a7 7 0 0 1-14 0c0-4.3 2.8-8 7-13Z"/><path fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" d="M8.4 14.6a3.8 3.8 0 0 0 3.2 3.6"/>'],
	"falls": ["#1e86dd", '<path fill="N" d="M1 3h7.6v5H6.8v7H1ZM15.4 3H23v12h-5.8V8h-1.8Z"/><path fill="A" d="M9.8 3h4.4v15H9.8Z"/><path fill="none" stroke="A" stroke-width="2.6" stroke-linecap="round" d="M2.6 20.6c2.4 0 2.4-1.4 4.7-1.4s2.4 1.4 4.7 1.4 2.4-1.4 4.7-1.4 2.4 1.4 4.7 1.4"/>'],
	"canyon": ["#c9772c", '<path fill="N" d="M1 3.4h8l-1 5 1.8 4-1.6 9.2H1ZM15.4 3.4H23v18.2h-7l-1.6-6 1.6-5Z"/><path fill="A" d="M10.8 21.6l1-7 1.6 7Z"/>'],
	"arch": ["#c9772c", '<path fill="N" d="M1.6 21.6V11C1.6 5.4 6 2.4 12 2.4S22.4 5.4 22.4 11v10.6h-6V13c0-2.6-1.8-3.8-4.4-3.8S7.6 10.4 7.6 13v8.6Z"/><circle cx="12" cy="17" r="2.6" fill="A"/>'],
	"spires": ["#c9772c", '<path fill="N" d="M9.4 21.6 12 1.2l3 20.4Z"/><path fill="A" d="M1.8 21.6 5 9l3 12.6ZM16.2 21.6 19 6.6l3.2 15Z"/>'],
	"table": ["#c9772c", '<path fill="N" d="M4.6 6h14.8l1 7.4L23 21.6H1l2.6-8.2Z"/><path fill="A" d="M4.3 8.2h15.4l.3 2.4H4Z"/>'],
	"hidden": ["#8b5cf6", '<path fill="N" d="M10.4 2.4 13 9.4l7 2.6-7 2.6-2.6 7-2.6-7-7-2.6 7-2.6Z"/><path fill="A" d="M19 1.2l1.2 3.2 3.2 1.2-3.2 1.2L19 10l-1.2-3.2-3.2-1.2 3.2-1.2ZM19 14.8l1 2.6 2.6 1-2.6 1-1 2.6-1-2.6-2.6-1 2.6-1Z"/>'],
	# what one goes somewhere for
	"trade": ["#e59a00", '<circle cx="12" cy="12" r="10.6" fill="N"/><path fill="none" stroke="A" stroke-width="2.5" stroke-linecap="round" d="M15.4 8.6c-.7-1-1.9-1.5-3.4-1.5-2 0-3.4.9-3.4 2.4 0 3.5 7 1.5 7 5 0 1.5-1.5 2.5-3.6 2.5-1.6 0-2.9-.6-3.6-1.6M12 4.6v14.8"/>'],
	"food": ["#e0453a", '<path fill="N" d="M3.4 1.6h1.8v6h1.4v-6h1.8v6h1.4v-6h1.8V8.8a4 4 0 0 1-2.6 3.7V22.4H6V12.5a4 4 0 0 1-2.6-3.7Z"/><path fill="A" d="M19.6 1.6v20.8h-3v-7.6h-2.2c0-7 1.2-11.8 5.2-13.2Z"/>'],
	"shirt": ["#8b5cf6", '<path fill="N" d="M8 2.4c.8 1.7 2.2 2.5 4 2.5s3.2-.8 4-2.5l7 4-2.2 5.2-2.8-.8V21.6H6V10.8l-2.8.8L1 6.4Z"/><path fill="A" d="M10.6 8.4h2.8v8h-2.8Z"/>'],
	"scissors": ["#d9468a", '<path fill="none" stroke="N" stroke-width="3" stroke-linecap="round" d="M5.4 2.4l9.2 13.2M18.6 2.4 9.4 15.6"/><g fill="none" stroke="A" stroke-width="2.7"><circle cx="6.8" cy="18.4" r="3.2"/><circle cx="17.2" cy="18.4" r="3.2"/></g>'],
	"tool": ["#4a7fd0", '<path fill="N" d="M21.9 6.3a6.2 6.2 0 0 1-8.3 7.4l-7.5 7.5a2.3 2.3 0 0 1-3.3-3.3l7.5-7.5A6.2 6.2 0 0 1 17.7 2.1l-3.5 3.5.8 3.4 3.4.8Z"/><circle cx="4.9" cy="19.1" r="1.2" fill="#fff"/>'],
	"anvil": ["#4a7fd0", '<path fill="N" d="M6.4 6.6h16.2c0 4-2.8 6-7 6.2v2.8l3.6 2.8V21H6.4v-2.6l3.2-2.8v-2.8C4.6 12.8 1.6 10.4 1 7.8h5.4Z"/><path fill="A" d="M8 1.8h8v2.8H8Z"/>'],
	"gem": ["#12a5b8", '<path fill="N" d="M6.4 2.6h11.2L23 9.2 12 22 1 9.2Z"/><path fill="A" d="M8.6 9.8h6.8L12 18ZM9.6 4.8h4.8l1.2 2.9H8.4Z"/>'],
	"music": ["#d9468a", '<path fill="N" d="M8.2 3.8 21 1.2v3.6L8.2 7.4Z"/><path fill="N" d="M8.2 5h2.6v13.4H8.2ZM18.4 3h2.6v12.8h-2.6Z"/><ellipse cx="7" cy="18.8" rx="4" ry="3.2" fill="A"/><ellipse cx="17.2" cy="16.2" rx="4" ry="3.2" fill="A"/>'],
	"games": ["#8b5cf6", '<rect x="2.4" y="4.4" width="11.6" height="16.4" rx="2" fill="A" transform="rotate(-12 8 12)"/><rect x="9.2" y="3.6" width="12" height="17" rx="2" fill="N" stroke="#fff" stroke-width="1.3" transform="rotate(8 15 12)"/><path fill="#fff" d="M15.4 7.8l3 4.4-3 4.4-3-4.4Z"/>'],
	"skull": ["#e0453a", '<path fill="N" d="M12 1.6c5.6 0 9.6 3.6 9.6 8.8 0 3-1.3 5.2-3.4 6.6V22H5.8v-5C3.7 15.6 2.4 13.4 2.4 10.4 2.4 5.2 6.4 1.6 12 1.6Z"/><circle cx="8.2" cy="10.8" r="2.5" fill="#fff"/><circle cx="15.8" cy="10.8" r="2.5" fill="#fff"/><path fill="#fff" d="M9 18h1.7v4H9ZM13.3 18H15v4h-1.7Z"/>'],
	"camera": ["#12a5b8", '<path fill="N" d="M8.4 3.6h7.2l1.8 3h3a2.2 2.2 0 0 1 2.2 2.2v10a2.2 2.2 0 0 1-2.2 2.2H3.6a2.2 2.2 0 0 1-2.2-2.2v-10a2.2 2.2 0 0 1 2.2-2.2h3Z"/><circle cx="12" cy="13.4" r="4.4" fill="A" stroke="#fff" stroke-width="1.6"/>'],
	"cross": ["#e0453a", '<path fill="A" d="M8.4 1.8h7.2v6.6h6.6v7.2h-6.6v6.6H8.4v-6.6H1.8V8.4h6.6Z"/>'],
}
## Names other parts of the game use for the same thing: pictures of Glyph, kinds of places.
const ALSO := {"m_nature": "nature", "m_town": "town", "m_ruin": "ruin", "m_works": "works", "m_cave": "cave", "pin": "spot", "star": "goal", "people": "person", "orbits": "station", "wrench": "tool", "bed": "home", "r_explorer": "goal", "heart": "cross", "map": "spot", "damage": "skull",
	"settlement": "town", "landmark": "monument", "cavern": "cave", "underground": "cave", "industrial": "works", "underwater": "water", "rift": "canyon", "springs": "water", "lake": "water", "region": "nature"}
const RIDES := {"ship_wren": "wren", "ship_heron": "heron", "ship_pelican": "pelican", "post_courier": "heron", "post_freighter": "pelican", "taxi_cab": "taxi", "taxi_liner": "taxi"} ## a vehicle that isn't here goes by its kind
const KINDS := {"ship": "heron", "rover": "rover", "hover": "hover", "boat": "boat", "submersible": "sub"}
const WORLDS := {"earth": "earth", "aeris": "cloud"}

static var made := {}

## The name of a sign that exists for whatever this is called, or `other`.
static func of(n: String, other := "spot") -> String:
	n = ALSO.get(n, n)
	return n if ART.has(n) else other
static func of_ride(item: String) -> String: return RIDES.get(item, KINDS.get(Data.item(item).get("vehicle", {}).get("kind", "ship"), "heron"))
static func of_world(p: Dictionary) -> String: return WORLDS.get(p.id, of(p.kind, "planet"))

## The colour a sign has when nobody asks for another one.
static func hue(n: String) -> Color: return Color(ART[of(n)][0])

## A colour of the screen's signs, made strong enough to stand on white. Without a colour of its own it becomes slate.
static func strong(c: Color) -> Color:
	if c.s < 0.12: return Color("6b7fa8")
	if bright(c) < 0.45: return Color(c, 1.0)
	c = Color.from_hsv(c.h, clampf(c.s * 1.5, 0.0, 1.0), c.v)
	while bright(c) > 0.42: c = Color.from_hsv(c.h, c.s, c.v * 0.95)
	return c
static func bright(c: Color) -> float: return c.srgb_to_linear().get_luminance() ## white is 1

static func tex(n: String, color := Color.TRANSPARENT) -> Texture2D:
	n = of(n)
	var a := "#" + (hue(n) if color.a == 0.0 else strong(color)).to_html(false)
	var k := n + a
	if made.has(k): return made[k]
	# 40 wide: the disc has a radius of 16, its shadow falls a little lower
	return _make(k, '<defs><radialGradient id="s" cx="20" cy="21" r="19" gradientUnits="userSpaceOnUse"><stop offset="0.78" stop-color="#050a1c" stop-opacity="0.62"/><stop offset="1" stop-color="#050a1c" stop-opacity="0"/></radialGradient></defs>'
		+ '<circle cx="20" cy="21" r="19" fill="url(#s)"/><circle cx="20" cy="20" r="16" fill="#fff"/><circle cx="20" cy="20" r="14.5" fill="none" stroke="%s" stroke-width="1.7"/><g transform="translate(9.44 9.44) scale(0.88)">%s</g>' % [a, ART[n][1].replace('"N"', '"%s"' % INK).replace('"A"', '"%s"' % a)])

## The point of a sign that says exactly where something is, or which way to turn. It points down.
static func tail() -> Texture2D:
	return made["tail"] if made.has("tail") else _make("tail", '<path d="M10.5 30 20 39.5 29.5 30Z" fill="#050a1c" fill-opacity="0.45"/><path d="M11 29 20 38 29 29 20 24Z" fill="#fff"/>')

static func _make(k: String, inside: String) -> Texture2D:
	var im := Image.new()
	im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40">%s</svg>' % inside, SIZE / 40.0)
	im.fix_alpha_edges()
	im.generate_mipmaps()
	made[k] = ImageTexture.create_from_image(im)
	return made[k]

## Draws a sign with its middle at `at`, `r` is the radius of the disc. `on` needs smooth textures, see `smooth`.
## `way` (a direction on the screen) gives it a point on that side.
static func draw(on: CanvasItem, n: String, at: Vector2, r: float, color := Color.TRANSPARENT, a := 1.0, way := Vector2.ZERO) -> void:
	var s := Vector2.ONE * r / DISC
	if way != Vector2.ZERO:
		on.draw_set_transform(at, way.angle() - PI / 2)
		on.draw_texture_rect(tail(), Rect2(-s * TAIL, s * TAIL * 2), false, Color(1, 1, 1, a))
		on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect(tex(n, color), Rect2(at - s, s * 2), false, Color(1, 1, 1, a))

static func smooth(on: CanvasItem) -> void: on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## A sign as a piece of a screen, for lists of places.
static func icon(n: String, side := 34.0) -> TextureRect:
	var t := Kit.icon(tex(n), side)
	smooth(t)
	return t
