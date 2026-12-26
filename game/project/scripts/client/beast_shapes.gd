class_name BeastShapes
extends RefCounted
## The body of every animal: chunky boxes in clean flat colours, after Jose's reference sheet. All numbers are in the
## animal's own dots; px says how big a dot is, so that the animal gets the height it has in animals.json.
## A new animal in animals.json works at once: "body" picks the plan, "variant_of" or SAME the closest relative, "size" the size.
## To give it a look of its own, add its colours to LOOK and a line to QUAD (four-legged) or a branch to its plan below.
## Front is +z, x is to its left, y is up; the origin is on the ground between the feet.

## Four-legged plan. tall: height of the drawing without ears and horns, leg: height of the belly, lw: width of a leg,
## body [width, height, length], front [extra width, extra height] of the front half, neck [width, depth] and where it
## starts [y, z], head [width, height, length, y of its bottom, z of its back], muz [width, height, length, higher than the head's bottom],
## eye [f front or s side, x or z, y above the head's bottom, width, height], foot: height of the darker foot, thigh: how far the thighs stand out
const QUAD := {
	"cow": {"tall": 22.0, "leg": 7.5, "lw": 4.0, "body": [11, 10, 18], "front": [0.6, 0.6], "neck": [7, 7, 13, 6], "head": [9, 9, 7, 13, 8], "muz": [8.2, 4.4, 2.4, 0.0], "eye": ["f", 3.0, 5.4, 3.0, 2.6], "foot": 2.6},
	"sheep": {"tall": 22.0, "leg": 7.0, "lw": 3.6, "body": [11.5, 10.5, 17], "front": [0.8, 0.5], "neck": [7, 7, 13, 5], "head": [7.6, 7.6, 6, 13, 9], "muz": [5.0, 3.4, 1.4, 0.6], "eye": ["f", 2.45, 5.6, 2.4, 2.4], "foot": 1.4, "thigh": 0.2},
	"pig": {"tall": 18.5, "leg": 5.5, "lw": 4.4, "body": [11.5, 10, 16], "front": [0.5, 0.4], "neck": [8, 8, 10, 5], "head": [11, 10.5, 8.5, 8, 6], "muz": [5.8, 4.0, 1.7, 1.6], "eye": ["f", 4.0, 6.4, 3.0, 2.2], "foot": 1.6, "thigh": 0.3},
	"horse": {"tall": 34.4, "leg": 10.0, "lw": 3.8, "body": [9.5, 9.5, 20], "front": [0.6, 0.4], "neck": [5.8, 8.0, 15, 7.5], "head": [7.8, 9.4, 9.2, 25.0, 8.4], "muz": [6.0, 5.2, 5.0, -0.6], "eye": ["s", 13.6, 5.6, 2.6, 2.6], "foot": 2.6},
	"deer": {"tall": 26.0, "leg": 9.5, "lw": 2.8, "body": [7, 8, 15.5], "front": [0.6, 0.4], "neck": [4.2, 5.2, 14, 5.6], "head": [6, 6.6, 6.4, 19.4, 6.6], "muz": [4.2, 3.4, 3.4, 0.3], "eye": ["s", 10.6, 4.2, 2.4, 2.2], "foot": 2.0},
	"rabbit": {"tall": 18.0, "leg": 4.6, "lw": 3.0, "body": [7.6, 7.4, 12.5], "front": [-0.6, -1.0], "neck": [4.6, 5, 9, 4], "head": [7, 7, 6.4, 11, 4.6], "muz": [3.2, 2.4, 0.9, 0.7], "eye": ["f", 2.6, 4.4, 1.8, 2.2], "foot": 1.0, "hop": true, "thigh": 0.6},
	"fox": {"tall": 18.0, "leg": 6.0, "lw": 3.0, "body": [7.4, 7.4, 16], "front": [0.6, 0.6], "neck": [5.4, 6, 10.5, 6], "head": [10, 8.6, 7, 9.4, 7], "muz": [4.8, 3.4, 3.8, 0.0], "eye": ["f", 3.1, 4.6, 2.8, 2.4], "foot": 2.8},
	"wolf": {"tall": 21.0, "leg": 7.4, "lw": 3.4, "body": [8, 8.2, 18.5], "front": [1.8, 1.4], "neck": [7, 7.4, 13, 7], "head": [9, 8, 7, 13, 9], "muz": [5, 3.9, 4.2, 0.0], "eye": ["f", 2.9, 5.0, 2.6, 2.2], "foot": 1.4},
	"brown_bear": {"tall": 22.0, "leg": 6.5, "lw": 5.2, "body": [14, 12.5, 22], "front": [0.6, 0.6], "neck": [10, 10, 13, 9], "head": [11.4, 10.4, 7.6, 9.4, 11], "muz": [6.6, 5.2, 3.4, 0.5], "eye": ["f", 3.9, 6.6, 2.6, 2.4], "foot": 1.2},
	"polar_bear": {"tall": 24.0, "leg": 7.5, "lw": 5.6, "body": [14, 13, 23], "front": [0.6, 0.6], "neck": [10, 10, 15, 9], "head": [10.4, 9.6, 8.4, 13.2, 11.5], "muz": [6.6, 5.2, 4.6, 0.4], "eye": ["f", 3.8, 6.4, 2.0, 2.2], "foot": 0.0},
	"reindeer": {"tall": 26.0, "leg": 9.0, "lw": 3.2, "body": [8.4, 9, 17], "front": [0.8, 0.6], "neck": [5.4, 6.4, 14, 6], "head": [6.8, 7, 7, 18.6, 7.4], "muz": [5, 4.0, 3.6, 0.0], "eye": ["s", 11.8, 4.6, 2.4, 2.2], "foot": 2.4},
	"goat": {"tall": 24.0, "leg": 8.0, "lw": 3.2, "body": [8.4, 9.2, 15], "front": [0.6, 0.3], "neck": [5, 6, 14, 5], "head": [6.6, 7.4, 6.6, 16.6, 6], "muz": [5, 3.8, 3.0, 0.0], "eye": ["s", 10.2, 4.8, 2.2, 2.2], "foot": 1.6},
	"camel": {"tall": 31.0, "leg": 12.0, "lw": 4.0, "body": [10, 9.5, 18], "front": [0.6, -0.4], "neck": [4.6, 5.8, 15, 13], "head": [6.4, 7, 7, 23.8, 11.5], "muz": [5.4, 5, 4.4, 0.0], "eye": ["s", 15.6, 4.8, 2.0, 2.2], "foot": 1.4, "thigh": 0.8},
	"elephant": {"tall": 33.0, "leg": 12.0, "lw": 7.0, "body": [19, 17, 25], "front": [0.8, 0.8], "neck": [13, 13, 22, 11], "head": [15, 16, 9, 16, 13], "muz": [0, 0, 0, 0], "eye": ["s", 19.4, 8.0, 2.8, 2.6], "foot": 1.4, "thigh": 0.4},
	"giraffe": {"tall": 50.0, "leg": 18.0, "lw": 3.4, "body": [9, 10, 16], "front": [0.8, 2.0], "neck": [4.4, 6.2, 25, 6.4], "head": [5.8, 6.4, 7, 43, 13], "muz": [4.4, 4, 3.8, 0.0], "eye": ["s", 17.6, 4.2, 2.2, 2.2], "foot": 2.0},
	"lion": {"tall": 21.0, "leg": 6.6, "lw": 4.0, "body": [9, 9, 19], "front": [0.6, 0.6], "neck": [7, 7, 12, 8], "head": [9.6, 9.4, 7.4, 10.4, 10], "muz": [6, 4.2, 2.4, 0.2], "eye": ["f", 3.4, 6.0, 2.8, 2.4], "foot": 1.4},
	"jaguar": {"tall": 18.0, "leg": 6.0, "lw": 3.6, "body": [8.6, 8, 18], "front": [0.6, 0.4], "neck": [6.4, 6.4, 10.5, 7], "head": [9, 8, 7, 9.6, 8.8], "muz": [5.6, 3.8, 3.0, 0.0], "eye": ["f", 3.1, 5.2, 2.6, 2.4], "foot": 1.6},
	"bison": {"tall": 27.0, "leg": 7.4, "lw": 4.4, "body": [11, 11, 21], "front": [2.6, 5.4], "neck": [10, 10, 15, 8], "head": [11, 12.5, 7.6, 8, 11], "muz": [6.2, 3.8, 1.8, -0.4], "eye": ["f", 4.0, 6.8, 2.6, 2.0], "foot": 1.8},
	"golem": {"tall": 27.0, "leg": 8.0, "lw": 6.6, "body": [15, 12, 19], "front": [3.4, 3.6], "neck": [9, 9, 17, 8], "head": [11, 9.6, 8.6, 13, 10.6], "muz": [0, 0, 0, 0], "eye": ["f", 3.0, 5.4, 3.4, 1.9], "foot": 2.4, "thigh": 0.8},
	"stalker": {"tall": 34.0, "leg": 19.0, "lw": 2.8, "body": [6.2, 7.0, 14], "front": [2.4, 2.6], "neck": [5.0, 5.6, 25, 6.4], "head": [6.6, 5.8, 8.0, 22.6, 10.0], "muz": [4.4, 2.6, 3.4, 0.0], "eye": ["f", 2.0, 3.8, 2.2, 1.3], "foot": 1.6, "thigh": 0.9},
	"panda": {"tall": 20.0, "leg": 5.0, "lw": 5.2, "body": [13, 12, 16], "front": [0.6, -0.6], "neck": [9, 8, 11, 6], "head": [13, 11, 8, 9, 7], "muz": [6, 4, 2.0, 0.9], "eye": ["f", 3.2, 5.9, 1.8, 1.8], "foot": 0.0, "thigh": 0.9},
}
## Colours, one list per coat an animal can be born with. What each stands for is said where the plan uses it (p[0] is the main one).
const LOOK := {
	"cow": [["#f6f3f0", "#54372c", "#f7b4b8", "#8d583a"], ["#4a4450", "#f6f3f0", "#f7b4b8", "#37323c"], ["#b8703f", "#f6ead9", "#f3b9a8", "#7d4727"]],
	"sheep": [["#f7f4f1", "#e3b98d"], ["#cdb89c", "#8a6a50"], ["#6d5c58", "#4a3c3a"]], "lilac_sheep": [["#a877ea", "#f3b4c8", "#573d7e"], ["#6fc9c4", "#f3d0c0", "#2e6068"]],
	"pig": [["#f596ab", "#dd7790"], ["#e8a58a", "#8c5a50"]], "shale_boar": [["#5d5a69", "#ecd0ab", "#454252"]],
	"chicken": [["#fbf9f7", "#ea3a34", "#f7a92c"], ["#b96f40", "#ea3a34", "#f7a92c"], ["#4a4656", "#ea3a34", "#f7a92c"]], "crest_hen": [["#f1ebf5", "#ff8f2c", "#f7a92c", "#e63a34"]],
	"duck": [["#fbf9f7", "", "#f7a42c"], ["#a98a64", "", "#f7a42c", "#2f8a58"]],
	"horse": [["#bd7740", "#4d3530", "#f4d9c4"], ["#e6cfa6", "#f7ecd6", "#f4d9c4"], ["#4c3f42", "#2c262c", "#9c8a88"], ["#b9b3b4", "#efeae6", "#e6d6d0"]],
	"deer": [["#c18150", "#f8ecdf", "#e8c79f", "#7d4e34"]], "amber_deer": [["#eda141", "#fbe5b4", "#ff9d1c", "#b9682a"]], "reindeer": [["#8f5a3b", "#f0dcc6", "#e6c5a2", "#533931"]],
	"rabbit": [["#f3f0f0", "#f5a99f"], ["#b9a08a", "#f0b9a6"], ["#8f8a92", "#eeb2ac"]],
	"fox": [["#f88f26", "#fdf5ee", "#4f2f2a"], ["#d9662c", "#fdf5ee", "#3c2628"]], "glass_fox": [["#7ccbfb", "#cdf0ff", "#53a6ee"]],
	"wolf": [["#a7a9b9", "#dedde4", "#6d6f82"], ["#6b6b7c", "#b9b9c6", "#474756"]],
	"brown_bear": [["#94603f", "#cf955f", "#74482f"]], "polar_bear": [["#f7f4f1", "#e6e0e0", "#e0d8d8"]], "bison": [["#75493a", "#523430", "#f6eadb", "#f3bba9"]], "panda": [["#f7f5f4", "#33303f"]],
	"goat": [["#f0e7df", "#b8a89a", "#a08c80", "#f4ccb0"], ["#b88b62", "#8c7664", "#6b4c3a", "#eed0b4"], ["#6a6068", "#9a8c86", "#463e46", "#c9a99a"]], "shale_goat": [["#c0b6c2", "#8f8798", "#504b5a", "#d8c8cc"]],
	"camel": [["#e5ac5b", "#bd8040"], ["#cf9160", "#9c6440"]], "dune_camel": [["#e2b684", "#bd8c60"]],
	"elephant": [["#9592a1", "#7b7889", "#fbf3e8"]], "giraffe": [["#fbc154", "#bf7631", "#fde6b4", "#8a4e2a"]],
	"lion": [["#f3b04c", "#b2572d", "#fde8c6", "#6d382b"]], "jaguar": [["#fbbd4b", "#74432a", "#fbeedd", "#6d382b"]],
	"penguin": [["#33509a", "#fbf3ec", "#fbad2a", "#2b2c47"]], "kangaroo": [["#d8996a", "#f8dfc6", "#7a4f3e"]],
	"parrot": [["#ee3a34", "#fbbf30", "#2f8a94", "#4c5cc4"], ["#2f86ea", "#fbc832", "#3aa8c0", "#2a4fb4"], ["#42b45c", "#fbc832", "#2f8a94", "#d8473a"]],
	"frog": [["#80c843", "#d9e682", "#5ea236"]], "crab": [["#f37230", "#cf5220"]], "glass_crab": [["#6197cc", "#62ecff", "#efbb68"]],
	"sea_turtle": [["#6fa94c", "#b1d862", "#f3e9a8"]], "seal": [["#c0bac3", "#dcd2cd", "#a29ca8"]],
	"salmon": [["#f58a80", "#6470b8", "#f9e9e8"]], "tuna": [["#5088da", "#f1f2f8", "#3c66b8"]], "clownfish": [["#fb8a2c", "#fdf6f1", "#3c2a34"]], "angelfish": [["#fccb34", "#2d3a74", "#62a8ea"]],
	"lantern_salmon": [["#6d70cc", "#ff83a6", "#efe7f6"]], "dolphin": [["#7797d8", "#e4e8f6", "#5f7ec0"]], "blue_whale": [["#34529c", "#f1eef8", "#22376f", "#86abec"]], "reef_shark": [["#879dc8", "#f0f1f8", "#6b82b0"]],
	"manta_ray": [["#44568c", "#eef0f8", "#344272"]], "sail_ray": [["#7284e2", "#efecfa", "#5868c4"]], "jellyfish": [["#d978f2", "#7f86ff", "#f0a6fa"]], "glow_jelly": [["#e06af0", "#7a74ff", "#ffa6f6"]],
	"squid": [["#d0749f", "#f59abf", "#a9527e"]], "ember_eel": [["#544c62", "#ffa52e", "#ff7a22"]],
	"cloud_grazer": [["#fdfbff", "#efc9e4", "#a98fd8"], ["#e4ecff", "#f7d6e8", "#8f9be0"], ["#ffe6f3", "#fff4fa", "#b98ac8"]], "aether_stag": [["#f3f1ff", "#ffffff", "#8fe6ff", "#b3add8"], ["#f7ead0", "#fffaf0", "#ffd977", "#b8a078"], ["#e2e6ff", "#ffffff", "#c9a4ff", "#9d9cd0"]],
	"nimbus_hare": [["#f6f6ff", "#ffb9cf", "#cfe2ff"], ["#dfe9ff", "#ffd0dc", "#ffffff"]], "aeris_ibex": [["#f1eae2", "#c9a86a", "#8d7f8c", "#f3dcc8"], ["#d9d5ea", "#e3c27a", "#77708f", "#f0dcec"]], "lightwing": [["#fffaf0", "#ffd77a", "#ffe9b8", "#ffb6d4"], ["#eef4ff", "#a8dcff", "#ffffff", "#c9b0ff"]],
	"thunderhog": [["#4c4468", "#75629f", "#9a3cff"]], "glass_scuttler": [["#4b4270", "#a94dff", "#372e52"]], "fen_lurker": [["#443e70", "#8a78c0", "#9a3cff"]],
	"storm_wisp": [["#8a55e8", "#c79bff", "#e2c4ff"]]}
const SAME := {"shale_boar": "pig", "cloud_grazer": "sheep", "aether_stag": "deer", "nimbus_hare": "rabbit", "aeris_ibex": "goat", "thunderhog": "pig", "stormfang": "wolf"}
const WHITE := Color("#fdfbf8")
const DARK := Color("#231d26")
const TW := {"twin": 1} ## the same again on the other side

enum {HIPS, CHEST, NECK, HEAD, EYES, TAIL, TAIL2, JAW, EAR, EAR_L, F1, F1L, F2, F2L, F3, F3L, B1, B1L, B2, B2L, B3, B3L, B4, B4L, TRUNK, TRUNK2}
## How the four-legged ones differ: bent: how much the hind legs are folded at rest (0 like pillars, 1 like a deer), lift: how high they
## pick up their feet, roll: how much they sway from side to side, low: how far they sink into their shoulders when walking,
## bounce: how much spring is in a step, calls: how often the mouth opens (0 never), brow: the look, above 0 stern, below 0 mild; toes: paws, not hooves
const GAIT := {
	"cow": {"bent": 0.55, "lift": 0.8, "roll": 1.3, "bounce": 0.7, "calls": 0.6, "brow": -0.05}, "sheep": {"bent": 0.5, "lift": 0.9, "bounce": 1.3, "calls": 1.0, "brow": 99.0},
	"pig": {"bent": 0.45, "lift": 0.8, "roll": 1.2, "bounce": 1.3, "calls": 0.8, "brow": -0.04}, "horse": {"bent": 1.0, "lift": 1.35, "roll": 0.7, "bounce": 1.2, "calls": 0.3},
	"deer": {"bent": 1.0, "lift": 1.3, "roll": 0.6, "bounce": 1.6, "calls": 0.1, "brow": -0.04}, "reindeer": {"bent": 0.9, "lift": 1.2, "roll": 0.8, "bounce": 1.1, "calls": 0.2},
	"rabbit": {"bent": 0.7, "calls": 0.0, "brow": -0.04, "toes": 1}, "fox": {"bent": 0.8, "lift": 1.1, "roll": 0.8, "low": 0.25, "bounce": 1.2, "calls": 0.4, "toes": 1},
	"wolf": {"bent": 0.8, "roll": 0.9, "low": 0.35, "calls": 0.5, "brow": 0.2, "toes": 1}, "brown_bear": {"bent": 0.35, "lift": 0.8, "roll": 2.0, "low": 0.3, "bounce": 0.6, "calls": 0.4, "toes": 1},
	"polar_bear": {"bent": 0.35, "lift": 0.8, "roll": 1.9, "low": 0.4, "bounce": 0.6, "calls": 0.3, "toes": 1}, "goat": {"bent": 0.8, "lift": 1.2, "bounce": 1.7, "calls": 1.0},
	"camel": {"bent": 0.7, "lift": 0.9, "roll": 1.7, "bounce": 0.8, "calls": 0.5, "brow": -0.1, "toes": 1}, "elephant": {"bent": 0.12, "lift": 0.6, "roll": 1.5, "bounce": 0.5, "calls": 0.5, "brow": -0.04, "toes": 1},
	"giraffe": {"bent": 0.8, "lift": 0.9, "roll": 0.8, "bounce": 0.8, "calls": 0.0, "brow": -0.04}, "lion": {"bent": 0.7, "roll": 1.2, "low": 0.6, "calls": 0.5, "brow": 0.16, "toes": 1},
	"jaguar": {"bent": 0.75, "roll": 1.1, "low": 0.9, "calls": 0.3, "brow": 0.18, "toes": 1}, "bison": {"bent": 0.5, "lift": 0.8, "roll": 1.3, "bounce": 0.6, "calls": 0.4, "brow": 0.12},
	"stalker": {"bent": 1.6, "lift": 1.7, "roll": 1.6, "low": 0.7, "bounce": 0.5, "calls": 0.3, "brow": 0.3, "toes": 1}, "panda": {"bent": 0.3, "lift": 0.8, "roll": 2.2, "bounce": 0.9, "calls": 0.2, "brow": 99.0, "toes": 1}}
## Their figure: tuck: how far the belly is drawn up behind the ribs (below 0 it hangs), slim: how much narrower the waist is, haunch: how
## far the thighs stand out behind, thin: how much thinner than the thighs the lower legs are, hoof: how much wider the feet are, tone: how
## strongly the layers differ
const FORM := {
	"cow": {"tuck": 0.0, "slim": 0.05, "haunch": 1.0, "thin": 0.9, "hoof": 0.5}, "sheep": {"tuck": 0.0, "slim": 0.0, "haunch": 0.2, "thin": 0.9, "hoof": 0.3},
	"pig": {"tuck": -0.05, "slim": -0.05, "haunch": 0.8, "thin": 1.2, "hoof": 0.3}, "horse": {"tuck": 0.2, "slim": 0.14, "haunch": 2.4, "thin": 1.1, "hoof": 0.9},
	"deer": {"tuck": 0.26, "slim": 0.18, "haunch": 2.2, "thin": 0.8, "hoof": 0.5}, "reindeer": {"tuck": 0.16, "slim": 0.1, "haunch": 1.8, "thin": 0.8, "hoof": 0.8},
	"rabbit": {"tuck": 0.12, "slim": 0.1, "haunch": 2.6, "thin": 0.5, "hoof": 0.4}, "fox": {"tuck": 0.2, "slim": 0.14, "haunch": 1.6, "thin": 0.7, "hoof": 0.5},
	"wolf": {"tuck": 0.28, "slim": 0.18, "haunch": 2.0, "thin": 0.8, "hoof": 0.6}, "brown_bear": {"tuck": 0.02, "slim": 0.04, "haunch": 1.0, "thin": 0.6, "hoof": 0.8},
	"polar_bear": {"tuck": 0.04, "slim": 0.06, "haunch": 1.0, "thin": 0.5, "hoof": 0.8}, "goat": {"tuck": 0.06, "slim": 0.06, "haunch": 1.2, "thin": 0.9, "hoof": 0.5},
	"camel": {"tuck": 0.24, "slim": 0.12, "haunch": 1.8, "thin": 1.1, "hoof": 0.9}, "elephant": {"tuck": 0.04, "slim": 0.04, "haunch": 0.8, "thin": 0.7, "hoof": 0.5, "tone": 0.7},
	"giraffe": {"tuck": 0.2, "slim": 0.12, "haunch": 1.4, "thin": 0.9, "hoof": 0.7}, "lion": {"tuck": 0.2, "slim": 0.14, "haunch": 2.0, "thin": 0.6, "hoof": 0.8},
	"jaguar": {"tuck": 0.18, "slim": 0.12, "haunch": 2.2, "thin": 0.6, "hoof": 0.8}, "bison": {"tuck": 0.18, "slim": 0.12, "haunch": 1.4, "thin": 1.1, "hoof": 0.4},
	"golem": {"tuck": 0.12, "slim": 0.1, "haunch": 1.0, "thin": 0.4, "hoof": 0.8},
	"stalker": {"tuck": 0.4, "slim": 0.3, "haunch": 1.4, "thin": 1.1, "hoof": 1.2}, "panda": {"tuck": -0.04, "slim": -0.03, "haunch": 0.8, "thin": 0.3, "hoof": 0.5}}
var s := Shaper.new()
var rest: Array = [] ## bone positions
var up: Array = [] ## each bone's parent
var plan := "" ## how it moves
var info := {} ## leg: length of a leg, nape and chest: where head and neck turn, hop, eats, trunk, fly, duck ...
var k := {}
var p: Array = [] ## colours
var px := 1.0
var alien := false
var shorn := false

static func coats(id: String) -> int: return LOOK[id].size() if LOOK.has(id) else 1

func build(kind: Dictionary, bald := false, coat := 0) -> BeastShapes:
	k = kind
	shorn = bald
	alien = k.get("planet", "") != "earth"
	var look: Array = LOOK.get(k.id, [k.get("colors", [k.color, k.get("color2", k.color)])])
	for c in look[coat % look.size()]: p.append(Color(c) if c != "" else WHITE)
	while p.size() < 4: p.append((p[1] if p.size() > 1 else p[0]).darkened(0.12))
	var body: String = k.get("body", "quadruped")
	if k.id == "frog": body = "frog"
	if k.id == "seal": body = "seal"
	match body:
		"bird": _parrot() if k.habitat == "air" else _bird()
		"biped": _penguin() if k.id == "penguin" else _kangaroo()
		"frog": _frog()
		"crab": _crab()
		"turtle": _turtle()
		"fish": _fish()
		"shark", "whale", "dolphin": SeaShapes.whale(self) if float(k.size[2]) > 6.0 else SeaShapes.swimmer(self)
		"seal": _seal()
		"ray": SeaShapes.ray(self)
		"jelly": _jelly()
		"squid": _eel() if k.id.contains("eel") else _squid()
		_: _quad()
	s.finish()
	return self

# ------------------------------------------------------------------ words the plans are written in
## The size of a dot, from the height of the drawing (or its length) in dots.
func _scale(dots: float, axis := 1) -> void:
	px = float(k.size[axis]) / dots
	s.px = px
	s.unit = px * 0.42

func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z) * px

## A box standing at height y; x and z are its middle.
func b(st: Dictionary, x: float, y: float, z: float, w: float, h: float, l: float, bone := 0, o := {}) -> void:
	s.box(st, v(x, y + h * 0.5, z), v(w, h, l), bone, o.get("turn", Vector3.ZERO), o)

## A shape with sloping sides: rows of [x, y, z, width, height, bone, second bone, its share] through its middle.
func taper(st: Dictionary, rows: Array, o := {}) -> void:
	s.loft(st, rows.map(func(r): return Shaper.at(r[0] * px, r[1] * px, r[2] * px, r[3] * px * 0.5, r[4] * px * 0.5, r[5], r[6] if r.size() > 6 else -1, r[7] if r.size() > 7 else 0.0)), o)

## Where a body made with taper() is at z: [y, width, height, bone, second bone, its share]. rows go along z, either way.
func along(rows: Array, z: float) -> Array:
	var n := rows.size()
	var way := signf(rows[n - 1][2] - rows[0][2])
	var i := 0
	while i < n - 2 and (rows[i + 1][2] - z) * way < 0.0: i += 1
	var a: Array = rows[i]
	var e: Array = rows[i + 1]
	var t := clampf((z - a[2]) / (e[2] - a[2]), 0.0, 1.0)
	var q := [lerpf(a[1], e[1], t), lerpf(a[3], e[3], t), lerpf(a[4], e[4], t), a[5], a[5], 0.0]
	if a.size() > 7 and a[7] > 0.0: q[4] = a[6]; q[5] = lerpf(a[7], 0.0, t)
	elif e.size() > 7 and e[7] > 0.0 and e[6] == a[5]: q[3] = e[5]; q[4] = a[5]; q[5] = lerpf(1.0, e[7], t)
	elif e[5] != a[5]: q[4] = e[5]; q[5] = t
	return q

## A plate lying on such a body from z0 to z1 and bending with it: the layers that make an animal more than a box.
## side "t", "b" or "r" (that one comes on both sides); from, to: which part of the breadth it covers, -1 to 1 (for "r" from the
## bottom to the top); thick: how far it stands out at z0 and at z1. Plates look layered when each starts thicker than the last one ended.
func plate(st: Dictionary, rows: Array, side: String, z0: float, z1: float, from: float, to: float, thick0: float, thick1: float, steps := 1, o := {}) -> void:
	var list := []
	for i in steps + 1:
		var z := lerpf(z0, z1, i / float(steps))
		var q := along(rows, z)
		var th := lerpf(thick0, thick1, i / float(steps))
		var sunk := 0.5
		var r: Array
		if side == "r": r = [q[1] * 0.5 + (th - sunk) * 0.5, q[0] + q[2] * 0.25 * (from + to), z, th + sunk, q[2] * 0.5 * (to - from)]
		else: r = [q[1] * 0.25 * (from + to), q[0] + (q[2] * 0.5 + (th - sunk) * 0.5) * (1.0 if side == "t" else -1.0), z, q[1] * 0.5 * (to - from), th + sunk]
		list.append(r + [q[3], q[4], q[5]])
	var hide: Array = [Shaper.LEFT] if side == "r" else [Shaper.BOTTOM if side == "t" else Shaper.TOP]
	taper(st, list, {"up": Vector3.UP, "skip": hide, "twin": 1 if side == "r" or from > 0.0 else -1}.merged(o, true))

## Everything added inside is only drawn from near: detail(func(): ...).
func detail(what: Callable) -> void:
	s.only = 1
	what.call()
	s.only = 0
## And something plain that stands in for it far away.
func afar(what: Callable) -> void:
	s.only = 2
	what.call()
	s.only = 0

func flat(c: Color, more := {}) -> Dictionary: return {"c": c, "tone": 0.0}.merged(more, true)
func coat(c: Color, more := {}) -> Dictionary: return {"c": c}.merged(more, true)
func glow(c: Color, k_ := 0.6, more := {}) -> Dictionary: return {"c": c, "tone": 0.07, "shine": [0.0, 0.3, k_]}.merged(more, true)

func bones(list: Array) -> void: # [position in dots, parent]
	for q in list:
		rest.append(q[0] * px)
		up.append(q[1])
## Pairs of bones, left then right.
func pair(q: Vector3, parent: int, step := 0) -> void: bones([[q, parent], [Vector3(-q.x, q.y, q.z), parent + step]])

## Square eyes: white outside, dark inside. side f: on the front (x from the middle), s: on the side (z along the head).
func eyes(side: String, x: float, y: float, z: float, w: float, h: float, bone: int, st := {}) -> void:
	var q := {"c": DARK, "eye": WHITE, "fine": 2.0, "white": 0.36}.merged(st, true)
	s.plate(q, v(x, y, z), Vector3.BACK if side == "f" else Vector3.RIGHT, Vector3.UP, w * px, h * px, bone, 1)

# ------------------------------------------------------------------ four legs
func _quad() -> void:
	plan = "quad"
	var id: String = k.id
	var like: String = id if QUAD.has(id) else (k.variant_of if QUAD.has(k.get("variant_of", "")) else SAME.get(id, ""))
	if like == "": # nobody drew it yet: the closest in shape
		var best := 1e9
		for q in QUAD:
			var d: float = absf(log(QUAD[q].body[2] / QUAD[q].tall * k.size[1] / float(k.size[2])))
			if d < best: best = d; like = q
	var o: Dictionary = QUAD[like]
	_scale(o.tall)
	var c := p[0] as Color
	var W: float = o.body[0]; var H: float = o.body[1]; var L: float = o.body[2]
	var leg: float = o.leg; var lw: float = o.lw
	var fw: float = W + o.front[0]; var fh: float = H + o.front[1]
	var hw: float = o.head[0]; var hh: float = o.head[1]; var hl: float = o.head[2]; var hy: float = o.head[3]; var hz: float = o.head[4]
	var hf := hz + hl
	var chest := Vector3(0, o.neck[2], o.neck[3])
	var nape := Vector3(0, hy + hh * 0.42, hz + 1.4)
	var ex: float = o.eye[1]
	var ey: float = hy + o.eye[2]
	var side: bool = o.eye[0] == "s"
	var fx := W * 0.5 - lw * 0.5
	var fz := L * 0.5 - lw * 0.62
	var bz := -L * 0.5 + lw * 0.62 + 0.4
	var ear := Vector3(hw * 0.42, hy + hh * 0.95, hz + 2.0)
	if like in ["cow", "sheep", "pig", "deer", "reindeer", "camel", "goat"]: ear = Vector3(hw * 0.5, hy + hh * 0.8, hz + 2.0)
	if like == "elephant": ear = Vector3(hw * 0.5, hy + hh * 0.75, hz + 2.4)
	var gait: Dictionary = GAIT.get(like, {"toes": 1, "brow": 0.2})
	var bent: float = gait.get("bent", 0.6)
	var joint := {"f": leg * 0.52, "knee": leg * 0.66, "kz": bz + leg * 0.13 * bent, "hock": leg * 0.4, "hz": bz - leg * 0.13 * bent}
	bones([[Vector3(0, leg + H * 0.6, -L * 0.3), -1], [Vector3(0, leg + H * 0.6, 0), HIPS], [chest, CHEST], [nape, NECK], [Vector3(0, ey, ex if side else hf), HEAD],
		[Vector3(0, leg + H * 0.86, -L * 0.48), HIPS], [Vector3(0, leg + H * 0.4, -L * 0.54), TAIL], [Vector3(0, hy + maxf(o.muz[3], 0.0) + 0.8, hf - hl * 0.45), HEAD]])
	pair(ear, HEAD)
	pair(Vector3(fx, leg + H * 0.3, fz), CHEST)
	pair(Vector3(fx, joint.f, fz), F1, 1)
	pair(Vector3(fx, maxf(o.foot, 1.0) + 0.3, fz), F2, 1)
	pair(Vector3(fx, leg + H * 0.35, bz), HIPS)
	pair(Vector3(fx, joint.knee, joint.kz), B1, 1)
	pair(Vector3(fx, joint.hock, joint.hz), B2, 1)
	pair(Vector3(fx, maxf(o.foot, 1.0) + 0.3, bz), B3, 1)
	s.first_twin = EAR
	info = {"leg": (leg + H * 0.3) * px, "hop": o.has("hop"), "eats": not k.has("glare") and not like in ["fox", "wolf", "brown_bear", "polar_bear", "lion", "jaguar"], "nape": rest[HEAD], "chest": rest[NECK], "wings": k.get("like", "") == "hare", "trunk": like == "elephant", "size": k.size[1], "gait": gait}

	# what is painted on
	var rear := coat(c); var fore := coat(c); var face := coat(c); var neck := coat(c)
	var thigh := coat(c); var shin := coat(c); var arm := coat(c); var hand := coat(c)
	var snout := flat(c)
	var foot: Color = p[1]
	match like:
		"cow":
			rear.marks = [["rl", 0, 4, 4, 0, p[1]], ["r", 6, 5.4, 10, 0, p[1]], ["l", 5, 3, 9, 8, p[1]], ["t", 0, 0, 3, 5, p[1]], ["t", 6, 6, 10, 0, p[1]], ["s", 1, 5, 5, 0, p[1]]]
			fore.marks = [["r", 1, 1, 5, 7, p[1]], ["l", 4, 5, 8, 0, p[1]], ["t", 4, 0, 8, 5, p[1]]]
			face.marks = [["rl", 2.4, 0, 0, 0, p[1]], ["e", 0, 0, 2.4, 0, p[1]], ["e", -2.4, 0, 0, 0, p[1]], ["b", 2.4, 0, 0, 0, p[1]]]
			arm.bands = [[0.45, 1.0, p[1]]]
			snout = flat(p[2], {"fine": 2.0, "marks": [["e", 1.5, 2, 2.5, 3.5, DARK.lerp(p[2], 0.25)], ["e", -2.5, 2, -1.5, 3.5, DARK.lerp(p[2], 0.25)]]})
		"sheep":
			foot = p[1].darkened(0.2) if not alien else p[2]
			face = flat(p[1]); shin = flat(p[1]); hand = flat(p[1])
			if shorn:
				var skin: Color = p[1].lerp(p[0], 0.55)
				rear = coat(skin); fore = coat(skin); neck = coat(skin); thigh = coat(skin); arm = coat(skin)
			else: for q in [rear, fore, neck, thigh, arm]: q.merge({"grain": "wool", "tone": 0.045 if not alien else 0.09}, true)
			snout = flat(p[1].lightened(0.12), {"fine": 2.0, "marks": [["e", 0.8, 1.7, 1.7, 2.6, DARK.lerp(p[1], 0.3)], ["e", -1.7, 1.7, -0.8, 2.6, DARK.lerp(p[1], 0.3)], ["e", 1.4, 0.5, -1.4, 1.0, p[1].darkened(0.35)]]})
			if alien: foot = p[2]; shin = flat(p[2]); hand = flat(p[2])
		"pig":
			snout = flat(p[1].lerp(c, 0.45), {"fine": 2.0, "marks": [["e", 1.2, 1.5, 2.0, 3.0, DARK], ["e", -2.0, 1.5, -1.2, 3.0, DARK]]})
			face.marks = [["e", 3.4, 0.6, -3.4, 1.2, p[1].darkened(0.2)]]
			if alien:
				for q in [rear, fore, face, neck, thigh, arm, shin, hand]: q.merge({"grain": "rock", "tone": 0.1}, true)
				snout = flat(p[1], {"fine": 2.0, "marks": [["e", 1.2, 1.5, 2.1, 2.8, DARK], ["e", -2.1, 1.5, -1.2, 2.8, DARK]]})
				face.marks = [["e", 1.6, 0, -1.6, 5.4, p[1]]]
				foot = p[2]
		"horse":
			foot = p[1].lerp(c, 0.15)
			snout = flat(p[2], {"fine": 2.0, "marks": [["e", 0.8, 2.6, 1.7, 3.8, DARK.lerp(p[2], 0.3)], ["e", -1.7, 2.6, -0.8, 3.8, DARK.lerp(p[2], 0.3)], ["t", 0, 0, 1.6, 0, c.lightened(0.12)]]})
			face.marks = [["e", 2, 3, -2, 0, c.lightened(0.12)]]
		"deer", "reindeer":
			foot = p[3]
			var pale: Color = p[1]
			rear.marks = [["t", 1.0, 1.0, -2.4, -1.0, pale], ["s", 1.6, 2, -1.6, 0, pale], ["rl", 1.0, -2.6, -2.4, 0, pale]] if like == "deer" else [["t", 2.0, 1.4, 0, -1.4, pale], ["rl", 3.0, -2.0, 0, 0, pale], ["s", 1.6, 1, -1.6, 0, pale]]
			fore.marks = [["e", 1.6, 0, -1.6, 0, pale if like == "reindeer" else c.lightened(0.18)]]
			neck.marks = [["b", 0, 0.6, 0, -0.6, pale if like == "reindeer" else c.lightened(0.18)]]
			for q in [rear, fore]: q.merge({"under": c.lightened(0.25), "low": 0.0})
			snout = flat(pale, {"fine": 2.0, "marks": [["e", 1.2, -1.5, -1.2, 0, p[3].darkened(0.3) if like == "deer" else Color("#d8645c")], ["t", 0, 0, 1.4, 0, c]]})
			if alien: for q in [rear, fore, face, neck]: q.shine = [0.0, 0.2, 0.12]
		"rabbit":
			foot = c.lightened(0.3)
			for q in [rear, fore, neck]: q.merge({"under": c.lightened(0.35), "low": 0.2})
			snout = flat(c.lightened(0.35), {"fine": 2.0, "marks": [["e", 0.9, -1.0, -0.9, 0, p[1].darkened(0.1)], ["e", 1.3, 0.2, -1.3, 0.7, p[1]]]})
		"fox":
			foot = p[2]
			face.marks = [["rl", 0, 0, 0, 3.4, p[1]], ["e", 0, 0, 0, 3.4, p[1]], ["b", 0, 0, 0, 0, p[1]]]
			fore.marks = [["e", 1.4, 0, -1.4, -1.0, p[1]], ["b", 2, 1.4, 0, -1.4, p[1]]]
			neck.marks = [["b", 0, 0.6, 0, -0.6, p[1]]]
			snout = flat(p[1], {"fine": 2.0, "marks": [["e", 1.4, -1.8, -1.4, 0, DARK], ["t", -1.0, 1.4, 0, -1.4, DARK], ["t", 0, 0, -1.6, 0, c]]})
			if alien:
				for q in [rear, fore, face, neck, thigh, arm, shin, hand, snout]: q.merge({"shine": [0.0, 0.6, 0.35], "tone": 0.12}, true)
				rear.merge({"back": p[1], "high": 0.86}); fore.merge({"back": p[1], "high": 0.86})
		"wolf":
			foot = p[1]
			face.marks = [["rl", 0, 0, 0, 3.4, p[1]], ["e", 0, 0, 0, 3.6, p[1]]]
			rear.merge({"back": p[2].lerp(c, 0.3), "high": 0.78, "under": p[1], "low": 0.2})
			fore.merge({"under": p[1], "low": 0.25, "marks": [["e", 1.6, 0, -1.6, -1.6, p[1]], ["t", 0, 2, 0, -2, p[2].lerp(c, 0.3)]]})
			neck.marks = [["b", 0, 0.6, 0, -0.6, p[1]]]
			hand.c = p[1]; shin.c = p[1]
			snout = flat(p[1].lightened(0.25), {"fine": 2.0, "marks": [["e", 1.3, -2.0, -1.3, 0, DARK], ["e", 2.2, 0.8, -2.2, 1.9, DARK.lerp(p[1], 0.55)], ["t", -1.0, 1.3, 0, -1.3, DARK], ["t", 0, 0, 1.0, 0, c]]})
		"brown_bear", "polar_bear":
			foot = p[2]
			var k_: Color = p[1]
			snout = flat(k_ if like == "brown_bear" else c.darkened(0.02), {"fine": 2.0, "marks": [["e", 1.8, -2.2, -1.8, -0.2, DARK], ["e", 2.9, 1.6, -2.9, -2.2, k_.darkened(0.5)], ["e", 1.6, 1.0, -1.6, 1.5, k_.darkened(0.5)]]})
		"goat":
			foot = p[2]
			snout = flat(p[3], {"fine": 2.0, "marks": [["e", 1.0, 2.2, 1.8, 3.0, DARK.lerp(p[3], 0.35)], ["e", -1.8, 2.2, -1.0, 3.0, DARK.lerp(p[3], 0.35)], ["e", 0.8, 0.8, -0.8, 1.2, p[3].darkened(0.4)], ["rl", 1.2, 0.8, 0, 1.2, p[3].darkened(0.4)]]})
			if alien:
				for q in [rear, fore, neck, thigh, arm]: q.merge({"grain": "rock", "tone": 0.07}, true)
				shin.c = p[2]; hand.c = p[2]
				snout.c = c.lightened(0.15)
		"camel":
			foot = p[1]
			snout = flat(c.lightened(0.1), {"fine": 2.0, "marks": [["rl", 1.0, 1.4, 0, 1.9, p[1].darkened(0.35)], ["e", 0, 1.4, 0, 1.9, p[1].darkened(0.35)], ["e", 1.1, 3.0, 1.8, 3.9, p[1].darkened(0.4)], ["e", -1.8, 3.0, -1.1, 3.9, p[1].darkened(0.4)]]})
			for q in [rear, fore]: q.merge({"under": p[1].lerp(c, 0.5), "low": 0.0})
		"elephant": foot = p[2].lerp(c, 0.45)
		"giraffe":
			foot = p[3]
			for q in [rear, fore, neck, thigh, arm]: q.net = [p[1], 4.2]
			for q in [rear, fore]: q.merge({"under": p[2], "low": 0.0})
			snout = flat(p[2], {"fine": 2.0, "marks": [["e", 0.7, 2.0, 1.4, 2.9, p[3]], ["e", -1.4, 2.0, -0.7, 2.9, p[3]], ["e", 0.8, 0.7, -0.8, 1.1, p[3]]]})
		"lion":
			foot = p[2]
			for q in [rear, fore]: q.merge({"under": p[2], "low": 0.0})
			snout = flat(p[2], {"fine": 2.0, "marks": [["e", 1.8, -1.0, -1.8, 0, p[3]], ["e", 2.4, -2.0, -2.4, -1.0, p[3]], ["e", 2.75, 1.0, -2.75, -2.0, p[3]], ["e", 1.6, 0.6, -1.6, 1.1, p[3]]]})
			face.marks = [["e", 0, 0, 0, 2.2, p[2]]]
		"jaguar":
			foot = p[2]
			for q in [rear, fore, thigh, arm]: q.spots = [p[1], 3.2, 0.9]
			neck.spots = [p[1], 3.0, 0.8]
			for q in [rear, fore]: q.merge({"under": p[2], "low": 0.24})
			face.merge({"fine": 2.0, "marks": [["rl", 0, 0, 0, 2.8, p[2]], ["e", 0, 0, 0, 2.8, p[2]], ["t", 1, 1.5, 2.2, 3, p[1]], ["t", 1, -3, 2.2, -1.5, p[1]], ["t", 3.4, 3.4, 4.8, 5.2, p[1]], ["rl", 1.2, 5, 2.6, 6.4, p[1]], ["rl", 4, 6, 5.4, 7.2, p[1]], ["rl", 3.2, 3.4, 4.4, 4.6, p[1]], ["t", 5.4, 1.6, 6.4, 2.8, p[1]], ["t", 5.4, -2.8, 6.4, -1.6, p[1]]]})
			snout = flat(p[2], {"fine": 2.0, "marks": [["e", 1.6, -1.0, -1.6, 0, p[3]], ["e", 2.2, -1.8, -2.2, -1.0, p[3]], ["e", 2.55, 0.9, -2.55, -1.8, p[3]], ["e", 1.4, 0.6, -1.4, 1.0, p[3]]]})
		"bison":
			foot = p[1]
			fore.c = p[1].lerp(c, 0.55); neck.c = p[1]; arm.c = p[1]; hand.c = p[1]
			for q in [fore, neck, arm]: q.merge({"grain": "wool", "tone": 0.08}, true)
			face.c = p[1].lerp(c, 0.25)
			snout = flat(p[3], {"fine": 2.0, "marks": [["e", 1.8, -2.0, -1.8, 0, DARK], ["e", 1.4, 0.6, -1.4, 1.4, p[3].darkened(0.3)]]})
		"golem":
			foot = p[1]
			for q in [rear, fore, face, neck, thigh, arm, shin, hand]: q.merge({"grain": "rock", "tone": 0.08}, true)
		"panda":
			foot = p[1]
			for q in [thigh, arm, shin, hand]: q.c = p[1]
			fore.marks = [["rltb", 2.0, 0, -1.4, 0, p[1]]]
			face.merge({"fine": 2.0, "marks": [["e", 1.3, 3.8, 5.0, 8.2, p[1]], ["e", -5.0, 3.8, -1.3, 8.2, p[1]]]})
			snout = flat(c, {"fine": 2.0, "marks": [["e", 1.7, -1.7, -1.7, -0.2, p[1]], ["e", 1.4, 0.8, -1.4, 1.2, c.darkened(0.35)]]})

	# body: a round rump, a narrower waist and a deep chest, in two halves that turn against each other a little
	var form: Dictionary = FORM.get(like, {})
	var tuck: float = form.get("tuck", 0.1); var slim: float = form.get("slim", 0.08)
	var cut := 0.08 * L
	if like == "bison": cut = -0.1 * L
	var z0 := -L * 0.5
	var z1 := cut + L * 0.1
	var mid := leg + H * 0.5
	var hind := [[0, mid + 0.5, z0, W - 1.8, H - 2.2, HIPS], [0, mid, z0 + 1.8, W + 0.2, H + 0.3, HIPS], [0, mid, z0 + L * 0.2, W, H, HIPS], [0, mid + H * tuck * 0.5, z1, W * (1.0 - slim), H * (1.0 - tuck), HIPS]]
	detail(taper.bind(rear, hind, {"bev": 0.2}))
	afar(taper.bind(rear, [hind[1], hind[3]].map(func(q): return [q[0], q[1], z0 if q == hind[1] else q[2]] + q.slice(3)), {"caps": "start"}))
	z0 = -cut
	z1 = L * 0.5 + 0.3
	var deep := fh + 0.25
	mid = leg - 0.25 + deep * 0.5
	var front := [[0, mid + deep * tuck * 0.36, z0, fw * (1.0 - slim * 0.8), deep * (1.0 - tuck * 0.72), CHEST], [0, mid, lerpf(z0, z1, 0.42), fw, deep, CHEST], [0, mid, z1 - 2.6, fw + 0.2, deep, CHEST], [0, mid + 0.2, z1, fw - 1.6, deep - 1.8, CHEST]]
	detail(taper.bind(fore, front, {"bev": 0.2}))
	afar(taper.bind(fore, [front[0], [0, mid, z1, fw - 0.4, deep - 0.4, CHEST]]))

	# neck: from inside the chest to inside the head, thick where it starts
	var n0 := chest - (nape - chest).normalized() * 2.0
	var nw: float = o.neck[0]; var nd: float = o.neck[1]
	var nape_rows := [[0, n0.y, n0.z, minf(nw + 1.6, fw - 1.0), nd + 1.8, NECK], [0, lerpf(n0.y, nape.y, 0.5), lerpf(n0.z, nape.z, 0.5), nw + 0.2, nd + 0.1, NECK], [0, nape.y, nape.z, nw - 0.4, nd - 0.6, NECK]]
	detail(taper.bind(neck, nape_rows, {"caps": "none", "bev": 0.2}))
	afar(taper.bind(neck, [nape_rows[0], nape_rows[2]], {"caps": "none"}))

	# head
	if like == "elephant": # the forehead slopes
		taper(face, [[0, hy + hh * 0.5, hz, hw - 1.0, hh - 1.0, HEAD], [0, hy + hh * 0.5, hz + hl * 0.55, hw, hh, HEAD], [0, hy + hh * 0.4, hf + 1.4, hw - 2.0, hh * 0.76, HEAD]], {"bev": 0.2})
	else:
		afar(b.bind(face, 0, hy, hz + hl * 0.5, hw, hh, hl, HEAD))
		detail(taper.bind(face, [[0, hy + hh * 0.5, hz, hw - 1.0, hh - 1.0, HEAD], [0, hy + hh * 0.5, hz + 1.3, hw, hh, HEAD], [0, hy + hh * 0.5, hf - 0.8, hw, hh, HEAD], [0, hy + hh * 0.5 - 0.1, hf, hw - 0.4, hh - 0.6, HEAD]], {"bev": 0.12}))
	var m: Array = o.muz
	if m[0] > 0.0:
		if like == "horse": taper(snout, [[0, hy + 3.4, hf - 0.2, m[0] + 0.4, 6.4, HEAD], [0, hy + 1.6, hf + m[2], m[0], m[1], HEAD]], {"caps": "end"})
		else: taper(snout, [[0, hy + m[3] + m[1] * 0.5, hf - 0.4, m[0] + 0.3, m[1] + 0.2, HEAD], [0, hy + m[3] + m[1] * 0.5, hf + m[2] - 0.5, m[0], m[1], HEAD], [0, hy + m[3] + m[1] * 0.5, hf + m[2], m[0] - 0.4, m[1] - 0.4, HEAD]], {"caps": "end"})
		# the lower jaw opens for grazing, calling and panting
		var low: float = hy + m[3] - (0.6 if like != "horse" else 1.4)
		var chin := flat(snout.c.darkened(0.07))
		detail(taper.bind(chin, [[0, low + 0.4, hf - hl * 0.5, m[0] - 0.6, 1.5, JAW], [0, low, hf + m[2] - 0.4, m[0] - 1.0, 1.2, JAW]]))
	_face_parts(o, gait, c, hw, hh, hl, hy, hz, hf, snout)
	var es := {}
	if like == "panda": es = {"pupil": p[1], "white": 0.5}
	if like == "polar_bear": es = {"white": 0.0}
	if like == "camel": es = {"white": 0.25}
	if like == "bison": es = {"eye": Color("#f7b24a")}
	if k.has("glare"): es = {"eye": Color(k.glare), "white": 1.0, "shine": [0.0, 0.0, 0.95]} # eyes of enemies shine in the dark
	if id == "shale_boar": es = {"eye": Color("#ffd24a"), "white": 0.45, "shine": [0.0, 0.0, 0.5]}
	eyes(o.eye[0], hw * 0.5 + 0.2 if side else ex, ey, ex if side else hf + 0.2, o.eye[3], o.eye[4], EYES, es)

	# legs in joints: shoulder, knee and hoof in front; hip, knee, hock and hoof behind
	var x := fx + float(o.get("thigh", 0.3)) + (fw - W) * 0.5
	var y0 := maxf(o.foot, 1.0)
	var sole := flat(foot) if o.foot > 0.0 else flat(hand.c.darkened(0.04))
	var up_ := {"twin": 1, "up": Vector3.BACK}
	var inner := {"twin": 1, "up": Vector3.BACK, "caps": "none"}
	var ax := x
	x = fx + float(o.get("thigh", 0.3))
	var kz: float = joint.kz; var hz_: float = joint.hz
	var thin: float = form.get("thin", 0.8); var hoof: float = form.get("hoof", 0.5); var haunch: float = form.get("haunch", 1.2)
	var layer: float = form.get("tone", 1.0)
	if not (like == "sheep" and not shorn):
		for q in [thigh, arm]: q.c = (q.c as Color).lightened(0.05 * layer)
	for q in [shin, hand]: q.c = (q.c as Color).darkened(0.07 * layer)
	detail(func() -> void:
		taper(arm, [[ax, leg + H * 0.5, fz - 0.6, lw - 0.4, lw + 0.6, F1], [ax + 0.1, leg + H * 0.18, fz + 0.1, lw + 0.5, lw + 0.8 + haunch * 0.6, F1], [ax, joint.f - 0.3, fz, lw - 0.3, lw - 0.1, F1]], up_)
		taper(hand, [[ax, joint.f + 0.6, fz, lw - 0.35, lw - 0.1, F2], [ax, joint.f * 0.6, fz, lw - thin, lw - thin, F2], [ax, y0 - 0.2, fz, lw - thin * 0.9, lw - thin * 0.8, F2]], inner)
		taper(sole, [[ax, y0 + 0.2, fz, lw - thin * 0.6, lw - thin * 0.5, F3], [ax, 0, fz + 0.3, lw + hoof * 0.5, lw + 0.4 + hoof, F3]], up_)
		taper(thigh, [[x, leg + H * 0.76, bz + 0.2, lw - 0.5, lw + 0.2 + haunch * 0.6, B1], [x + 0.1, leg + H * 0.34, bz + 0.3, lw + 0.5, lw + 1.6 + haunch, B1], [x, joint.knee - 0.4, kz, lw - 0.2, lw + 0.4, B1]], up_)
		taper(shin, [[x, joint.knee + 0.7, kz, lw - 0.25, lw + 0.3, B2], [x, joint.hock - 0.3, hz_, lw - thin, lw - thin * 0.6, B2]], inner)
		taper(shin, [[x, joint.hock + 0.6, hz_ - 0.1, lw - thin * 0.9, lw - 0.1, B3], [x, y0 - 0.2, bz, lw - thin, lw - thin, B3]], {"twin": 1, "up": Vector3.BACK, "caps": "start"})
		taper(sole, [[x, y0 + 0.2, bz, lw - thin * 0.6, lw - thin * 0.5, B4], [x, 0, bz + 0.3, lw + hoof * 0.5, lw + 0.4 + hoof, B4]], up_)
	)
	afar(func() -> void:
		taper(arm, [[ax, leg + H * 0.36, fz, lw, lw + 0.8, F1], [ax, joint.f - 0.3, fz, lw, lw, F1]], {"twin": 1, "up": Vector3.BACK, "caps": "start"})
		var ends := {"tip": sole.c, "tip0": 0.68}
		taper(hand.merged(ends), [[ax, joint.f + 0.6, fz, lw - 0.4, lw - 0.3, F2], [ax, 0, fz, lw - 0.4, lw - 0.3, F2]], inner)
		taper(thigh, [[x, leg + H * 0.5, bz, lw, lw + 1.8, B1], [x, joint.knee - 0.4, kz, lw, lw + 0.8, B1]], {"twin": 1, "up": Vector3.BACK, "caps": "start"})
		taper(shin.merged(ends), [[x, joint.knee + 0.7, kz, lw - 0.4, lw, B2], [x, 0, bz, lw - 0.4, lw - 0.3, B2]], inner)
	)
	detail(func() -> void:
		var dark := flat(sole.c.darkened(0.3))
		for q in [[F3, fz, ax], [B4, bz, x]]:
			if gait.has("toes"): # three toes
				for i in 2: b(flat(sole.c.lightened(0.05)), q[2] + (i - 0.5) * lw * 0.62, 0, q[1] + (lw + hoof) * 0.5 + 0.75, lw * 0.36, y0 * 0.55, 0.9, q[0], TW)
			else: b(dark, q[2], 0, q[1] + (lw + hoof) * 0.5 + 0.55, 0.7, y0 * 0.75, 0.5, q[0], TW) # a split hoof
		b(coat(hand.c.lightened(0.05), {"tone": 0.0}), ax, joint.f - 0.5, fz + lw * 0.5 - 0.1, lw - 0.8, 1.5, 0.7, F2, TW) # knee
	)
	if not like in ["sheep", "cow", "bison", "elephant", "camel", "panda", "golem", "stalker"] and k.get("like", "") != "hound": detail(func() -> void: # the back in plates, a breast in front
		var spine := coat(((rear.get("back", c)) as Color).darkened(0.15 * layer), {"tone": 0.04})
		if rear.has("grain"): spine.grain = rear.grain
		plate(spine, front, "t", z1 - 1.0, z0 + 0.6, -0.5, 0.5, 0.35, 0.6)
		plate(spine, hind, "t", 0.4, -L * 0.5 + 1.0, -0.56, 0.56, 0.7, 0.3)
		if not rear.has("net") and not rear.has("spots"): # ribs and shoulder blades
			plate(coat((fore.c as Color).lightened(0.1 * layer), {"tone": 0.03}), front, "r", z1 - 0.8, z0 + (z1 - z0) * 0.3, -0.1, 0.72, 0.5, 0.35)
			plate(coat((rear.c as Color).darkened(0.09 * layer), {"tone": 0.03}), hind, "r", 0.2, -L * 0.3, -0.5, 0.44, 0.15, 0.4)
		if like != "reindeer": b(coat((fore.c as Color).lightened(0.12), {"tone": 0.03}), 0, leg + 0.6, z1 + 0.3, fw * 0.62, fh * 0.6, 1.4, CHEST)
	)

	_head_parts(like, id, c, hw, hh, hl, hy, hz, hf, ear)
	_body_parts(like, id, c, leg, W, H, L, fw, fh)

## What every face has: brows, the edge around the eye, cheeks, the bridge of the nose.
func _face_parts(o: Dictionary, gait: Dictionary, c: Color, hw: float, hh: float, hl: float, hy: float, hz: float, hf: float, snout: Dictionary) -> void:
	var e: Array = o.eye
	var m: Array = o.muz
	var ey: float = hy + e[2]
	var mood: float = gait.get("brow", 0.0)
	var skin: Color = p[1] if k.id.ends_with("sheep") else c
	var brow := flat(skin.darkened(0.14) if k.id != "cow" else p[1].lerp(c, 0.12))
	var rim := flat(skin.darkened(0.3))
	detail(func() -> void:
		if mood < 9.0:
			if e[0] == "f":
				b(rim, e[1], ey - e[4] * 0.5 - 0.3, hf, e[3] + 0.6, e[4] + 0.6, 0.3, HEAD, TW)
				var wide := minf(e[3] + 0.9, (hw * 0.5 + 0.2 - e[1]) * 2.0)
				b(brow, e[1], ey + e[4] * 0.5 + 0.6, hf + 0.05, wide, 0.8, 0.8, HEAD, {"twin": 1, "turn": Vector3(0, 0, mood)})
			else:
				b(rim, hw * 0.5, ey - e[4] * 0.5 - 0.3, e[1], 0.3, e[4] + 0.6, e[3] + 0.6, HEAD, TW)
				b(brow, hw * 0.5 + 0.1, ey + e[4] * 0.5 + 0.5, e[1] + 0.1, 0.7, 0.8, e[3] + 0.9, HEAD, {"twin": 1, "turn": Vector3(mood, 0, 0)})
		if m[0] <= 0.0 or k.id.ends_with("sheep"): return
		b(coat(skin.lightened(0.05), {"tone": 0.0}), hw * 0.5, hy + 0.5, hz + hl * 0.42, 0.7, hh * 0.4, hl * 0.62, HEAD, TW) # cheeks
		if m[2] >= 2.0 and k.get("variant_of", k.id) != "horse": b(flat(skin.darkened(0.05)), 0, hy + m[3] + m[1] - 0.35, hf + m[2] * 0.36, m[0] * 0.5, 0.9, m[2] * 0.75, HEAD)
	)

func _head_parts(like: String, id: String, c: Color, hw: float, hh: float, hl: float, hy: float, hz: float, hf: float, ear: Vector3) -> void:
	var top := hy + hh
	var x := hw * 0.5
	match like:
		"cow":
			b(flat(p[3], {"marks": [["e", 0.8, 0.8, 0, -0.8, p[3].lightened(0.25)]]}), x + 1.6, top - 3.4, hz + 2.0, 3.6, 3.0, 1.8, EAR, TW)
			b(flat(p[0]), 0, top - 0.6, hz + 3.0, 4.6, 1.4, 4.4, HEAD)
			b(flat(p[0].darkened(0.05)), 0, top - 1.8, hf - 0.2, 3.0, 2.2, 1.2, HEAD)
			taper(flat(Color("#e9d9bd"), {"tip": Color("#8a7560"), "tip0": 0.6}), [[x - 0.6, top - 0.6, hz + 2.6, 1.8, 1.8, HEAD], [x + 1.6, top + 0.8, hz + 2.8, 1.5, 1.5, HEAD], [x + 2.0, top + 3.0, hz + 3.2, 0.8, 0.8, HEAD]], {"twin": 1, "caps": "end"})
		"sheep":
			b(flat(p[1] if not alien else p[0], {"marks": [["e", 1.0, 0.7, 0, -0.7, p[1].lightened(0.2)]]}), x + 1.4, top - 3.2, hz + 1.8, 3.2, 2.6, 1.8, EAR, TW)
			if not shorn:
				var wool := coat(p[0], {"grain": "wool", "tone": 0.045 if not alien else 0.09})
				b(wool, 0, hy + 1.2, hz + 1.3, hw + 1.6, hh + 0.2, 4.4, HEAD)
				b(wool, 0, top - 0.5, hz + 3.0, hw + 0.8, 2.4, 6.4, HEAD)
			else: b(coat(p[0], {"grain": "wool", "tone": 0.045}), 0, top - 0.4, hz + 2.4, hw - 1.4, 1.2, 4.0, HEAD)
		"pig":
			b(flat(c if not alien else p[2]), x - 0.6, top - 3.6, hz + 2.2, 2.6, 4.4, 3.6, EAR, TW)
			if alien: # stacked slabs of rock on head and back, small tusks
				var rock := coat(p[2], {"grain": "rock", "tone": 0.1})
				b(rock, 0, top - 0.6, hz + 3.0, 8, 1.8, 6, HEAD)
				b(flat(p[1].lightened(0.4)), 3.2, hy + 1.0, hf + 1.0, 1.0, 2.6, 1.0, HEAD, TW)
		"horse":
			b(flat(c, {"marks": [["e", 0.5, 0.4, -0.5, -0.5, p[1].lerp(c, 0.4)]]}), x - 1.2, top - 0.6, hz + 1.8, 1.9, 3.2, 1.4, EAR, TW)
			var hair := coat(p[1], {"tone": 0.1})
			b(hair, 0, top - 0.8, hz + 3.6, 2.6, 2.0, 5.4, HEAD)
			for i in 4: b(hair if i % 2 else coat(p[1].lightened(0.07), {"tone": 0.08}), 0, top - 4.0 - i * 3.5, hz - 1.3 - [0.0, 1.0, 1.0, 1.6][i], 3.4 + (i % 2) * 0.8, 4.1, [3.8, 5.0, 5.0, 5.4][i], NECK if i else HEAD)
			detail(func() -> void:
				taper(hair, [[0, top - 0.2, hf - 1.6, 2.8, 2.0, HEAD], [0.3, top - 3.6, hf + 0.7, 1.6, 1.0, HEAD]], {"up": Vector3.BACK})
				for i in 3: b(hair, 2.4, top - 6.4 - i * 3.6, hz - 0.6 - i * 0.7, 0.9, 4.4, 2.6, NECK, {"twin": 1, "turn": Vector3(-0.25, 0, 0)}))
		"deer", "reindeer":
			b(flat(c, {"marks": [["e", 0.8, 0.6, -0.4, -0.5, p[1]]]}), x + 1.4, top - 2.6, hz + 1.4, 3.4, 2.0, 1.4, EAR, {"twin": 1, "turn": Vector3(0, 0, 0.25)})
			var horn := flat(p[2], {"tip": p[2].lightened(0.25), "tip0": 0.7})
			if alien: horn = glow(p[2], 0.55, {"tone": 0.0, "tip": p[2].lerp(Color("#ffd24a"), 0.5), "tip0": 0.6})
			var a := 1.0 if like == "deer" else 1.25
			for q in [[1.5, 0.0, 0.0, 1.3, 2.6, 1.3], [2.9, 2.0, -0.6, 4.0, 1.3, 1.3], [4.5, 2.6, -0.6, 1.3, 5.4, 1.3], [2.6, 3.0, -0.4, 1.1, 3.4, 1.1], [5.6, 4.6, 0.2, 2.6, 1.1, 1.1]] + ([[4.5, 3.0, 1.4, 1.1, 1.1, 3.4], [3.6, 6.4, -0.6, 2.4, 1.1, 1.1]] if like == "reindeer" else [[6.6, 4.8, 0.2, 1.1, 2.4, 1.1]]):
				s.only = 1 if minf(q[3], minf(q[4], q[5])) < 1.2 and q[4] < 2.0 else 0 # the small points only from near
				b(horn, q[0] * a, top - 0.4 + q[1] * a, hz + 2.6 + q[2] * a, q[3] * a, q[4] * a, q[5] * a, HEAD, TW)
			s.only = 0
		"rabbit": b(flat(c, {"fine": 2.0, "marks": [["e", 0.6, 0.8, -0.6, -1.0, p[1]]]}), 1.8, top - 0.5, hz + 2.0, 2.4, 7.6, 1.3, EAR, {"twin": 1, "turn": Vector3(-0.08, 0, -0.1)})
		"fox", "wolf":
			var dark: Color = p[2]
			var st := flat(c, {"fine": 2.0, "marks": [["rlbse", 0, 0, 0, 0, dark if like == "fox" else c.darkened(0.08)], ["t", 0, 0.9, 3.0, -0.9, c if like == "fox" else p[1].lerp(Color("#e8b8a0"), 0.35)]]})
			if alien: st = glow(p[0], 0.6)
			taper(st, [[x - 1.9, top - 0.6, hz + 2.4, 3.8, 1.9, EAR], [x - 0.9, top + (4.2 if like == "fox" else 3.8), hz + 2.0, 1.2, 1.3, EAR]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
			if like == "wolf": 
				b(coat(p[0], {"marks": [["rl", 0, 0, 0, 2.4, p[1]]]}), 0, hy - 0.6, hz + 1.2, hw + 1.0, hh - 0.6, 3.0, HEAD)
				if id == like:
					b(coat(p[2].lerp(c, 0.3)), 0, hy - 1.6, hz - 1.6, hw + 0.4, hh + 0.4, 3.2, NECK)
					b(coat(p[1]), 0, hy - 4.0, hz + 1.8, hw - 3.0, 4.4, 3.0, NECK)
			var ruff := flat(p[1], {"shine": [0, 0.5, 0.3]} if alien else {})
			if id == like or like == "fox": detail(func() -> void:
				for q in ([[0.6, 1.0, 5.4, 3.4, -1.2], [3.4, 0.4, 4.6, 3.0, 0.6]] if like == "fox" else [[-0.6, -0.4, 6.0, 3.6, -1.6], [2.4, -0.2, 5.4, 3.4, 0.2], [5.0, 0.0, 4.6, 3.0, 1.8]]):
					taper(ruff if like == "fox" or q[0] < 0 else flat(p[1].lerp(c, 0.4)), [[x - 0.4, hy + q[0] + 2.0, hz + 4.0 + q[1], 1.2, q[3], HEAD], [x + 1.7, hy + q[4] + 0.6, hz + 4.0 + q[1] - q[2], 0.7, 1.0, HEAD]], {"twin": 1, "caps": "end"}))
			if like == "fox": b(flat(p[1], {"shine": [0, 0.5, 0.3]} if alien else {}), 0, hy - 2.8, hz + 3.4, 4.6, 3.2, 3.2, NECK)
		"brown_bear", "polar_bear": b(flat(c, {"marks": [["e", 0.8, 0.8, -0.8, -0.8, p[2]]]}), x - 0.6, top - 1.8, hz + 1.8, 3.0, 3.2, 1.8, EAR, TW)
		"lion", "jaguar":
			b(flat(c, {"marks": [["e", 0.7, 0, -0.7, -0.8, p[2]]]}), x + (0.2 if like == "lion" else -1.2), top - (2.0 if like == "lion" else 0.8), hz + (5.4 if like == "lion" else 2.4), 2.6, 2.6, 1.5, EAR, TW)
			if like == "lion":
				var m := coat(p[1], {"grain": "wool", "tone": 0.09})
				b(m, 0, hy - 3.0, hz + 2.6, hw + 5.6, hh + 5.6, 4.6, HEAD)
				b(m, 0, hy - 5.0, hz - 0.8, hw + 3.2, hh + 6.0, 4.6, NECK)
				b(m, 0, top - 0.6, hz + 5.0, hw - 1.4, 2.4, 3.6, HEAD)
				var light := coat(p[1].lightened(0.09), {"grain": "wool", "tone": 0.07})
				b(light, x + 0.9, hy - 2.0, hz + 5.2, 2.4, 9.0, 2.6, HEAD, TW)
				b(light, 0, hy - 4.2, hz + 5.0, 8.0, 4.6, 3.0, HEAD)
				b(light, 0, top + 1.6, hz + 2.4, hw + 1.0, 2.4, 3.6, HEAD)
				b(light, x + 2.6, hy + 1.0, hz + 1.6, 1.8, 7.0, 3.4, HEAD, TW)
		"camel": b(flat(c), x + 0.4, top - 2.4, hz + 1.0, 2.2, 2.0, 1.6, EAR, TW)
		"goat":
			b(flat(c, {"marks": [["e", 0.6, 0.5, -0.3, -0.5, p[3]]]}), x + 1.2, top - 3.0, hz + 1.6, 3.0, 1.8, 1.4, EAR, {"twin": 1, "turn": Vector3(0, 0, -0.2)})
			var horn := flat(p[1], {"bands": [[0.3, 0.42, p[1].darkened(0.14)], [0.62, 0.74, p[1].darkened(0.14)]]})
			b(horn, 1.7, top - 0.4, hz + 2.8, 1.7, 3.0, 1.9, HEAD, {"twin": 1, "turn": Vector3(-0.25, 0, 0)})
			b(horn, 2.0, top + 2.0, hz + 0.8, 1.6, 1.7, 3.8, HEAD, {"twin": 1, "turn": Vector3(-0.1, 0.1, 0)})
			b(horn, 2.4, top + 0.6, hz - 1.6, 1.3, 2.6, 1.3, HEAD, {"twin": 1, "turn": Vector3(0.4, 0, 0)})
			taper(flat(c.darkened(0.1)), [[0, hy + 0.4, hf + 0.8, 2.8, 2.2, JAW], [0, hy - 4.4, hf + 0.2, 1.0, 0.9, JAW]], {"caps": "end"})
		"elephant":
			var skin := coat(c, {"tone": 0.05})
			b(coat(c.darkened(0.06), {"marks": [["e", 1.2, 1.2, 0, -1.2, c.lightened(0.12)]]}), x + 4.2, hy + 2.6, hz + 2.4, 9.4, 12.4, 1.4, EAR, {"twin": 1, "turn": Vector3(0, 0.45, 0)})
			detail(func() -> void: b(coat(c.darkened(0.14)), x + 3.6, hy - 0.2, hz + 1.4, 6.6, 5.0, 1.2, EAR, {"twin": 1, "turn": Vector3(0, 0.45, 0.12)}))
			bones([[Vector3(0, hy + 8, hf + 1.0), HEAD], [Vector3(0, hy - 0.5, hf + 2.6), TRUNK]])
			taper(skin, [[0, hy + 8.4, hf + 0.2, 7.4, 6.6, TRUNK], [0, hy + 4.6, hf + 2.0, 6.4, 5.6, TRUNK], [0, hy - 1.2, hf + 2.6, 5.2, 4.8, TRUNK]], {"caps": "end"})
			b(skin, 0, hy - 6.6, hf + 2.6, 4.4, 6.4, 4.0, TRUNK2)
			b(coat(c.darkened(0.08)), 0, hy - 8.6, hf + 3.6, 3.8, 2.6, 4.4, TRUNK2)
			taper(flat(p[2]), [[5.2, hy + 2.6, hf + 0.4, 2.2, 2.4, HEAD], [5.4, hy - 2.4, hf + 2.0, 2.1, 2.3, HEAD], [5.4, hy - 4.2, hf + 5.6, 1.7, 1.8, HEAD], [5.2, hy - 3.2, hf + 8.6, 1.0, 1.0, HEAD]], {"twin": 1, "caps": "end"})
		"giraffe":
			b(flat(c, {"marks": [["e", 0.7, 0.5, -0.4, -0.4, p[2]]]}), x + 1.2, top - 2.6, hz + 1.2, 3.0, 1.8, 1.2, EAR, {"twin": 1, "turn": Vector3(0, 0, 0.2)})
			b(flat(c, {"grain": "plain"}), 1.6, top - 0.2, hz + 2.4, 1.2, 2.2, 1.2, HEAD, TW)
			b(flat(p[3]), 1.6, top + 1.8, hz + 2.4, 1.6, 1.4, 1.6, HEAD, TW)
		"bison":
			var m := coat(p[1].lerp(c, 0.4), {"grain": "wool", "tone": 0.09})
			b(m, 0, top - 4.4, hz + 3.4, hw + 1.0, 6.0, 7.4, HEAD)
			b(flat(p[1]), x + 0.8, hy + 5.0, hz + 1.8, 2.4, 2.6, 1.6, EAR, TW)
			b(flat(p[2]), x + 1.7, top - 6.0, hz + 5.6, 3.0, 2.2, 2.2, HEAD, TW)
			b(flat(p[2].lightened(0.2)), x + 2.9, top - 4.4, hz + 5.6, 1.7, 4.6, 1.7, HEAD, TW)
			b(m, 0, hy - 3.0, hz + 4.2, 5.0, 4.0, 4.0, HEAD)
		"panda": b(flat(p[1]), x - 1.4, top - 1.4, hz + 2.6, 3.8, 3.6, 2.0, EAR, TW)

func _body_parts(like: String, id: String, c: Color, leg: float, W: float, H: float, L: float, fw: float, fh: float) -> void:
	var back := leg + H
	var z := -L * 0.5
	match like:
		"cow", "bison":
			b(flat(c), 0, back - 8.0, z - 0.6, 1.3, 7.4, 1.2, TAIL)
			b(flat(p[1]), 0, back - 11.0, z - 0.6, 2.0, 3.6, 1.8, TAIL2)
			if like == "cow": b(flat(p[2]), 0, leg - 1.8, -L * 0.18, 5, 2.0, 5, HIPS)
			else:
				b(coat(p[1].lerp(c, 0.55), {"grain": "wool", "tone": 0.08}), 0, leg + fh - 1.0, L * 0.2, fw - 3.4, 2.6, L * 0.32, CHEST)
				b(coat(p[1].lerp(c, 0.8), {"grain": "wool", "tone": 0.08}), 0, back - 1.0, -0.6, W - 1.0, 3.4, 5.0, HIPS)
		"sheep":
			b(coat(p[0], {"grain": "wool"}) if not shorn else flat(p[1]), 0, back - 5.0, z - 0.7, 3.4 if not shorn else 2.0, 4.0, 1.8, TAIL)
			if not shorn:
				var wool := coat(p[0], {"grain": "wool", "tone": 0.045 if not alien else 0.09})
				b(wool, 0, back - 0.6, -0.4, W - 2.0, 1.5, L - 3.0, HIPS)
				if alien: # curls as blocks
					var lift := [0.0, 0.03, -0.06]
					for i in 9:
						var tint: Color = p[0].lightened(lift[i % 3]) if lift[i % 3] >= 0 else p[0].darkened(-lift[i % 3])
						s.only = i % 2 # every other one only from near
						b(coat(tint, {"grain": "plain"}), W * 0.5 + 0.1 + (i % 3) * 0.16 + (i / 3) * 0.05, leg + 0.6 + [0.0, 5.0, 2.4][i % 3] + (i % 2) * 0.8, z + 1.8 + (i / 3) * 5.0 + [0.0, 1.6, 3.0][i % 3], 1.7, 3.6, 3.8, HIPS if i < 5 else CHEST, TW)
					s.only = 0
				else:
					b(wool, 0, leg + 1.6, -0.2, W + 1.1, H - 3.4, L - 2.4, HIPS)
					detail(func() -> void: # tufts, each a little prouder than the wool under it
						for q in [[0.0, 3.4, -4.6, 5.4, 4.6, 0.9], [0.0, 0.2, -0.6, 4.6, 5.0, 1.3], [0.0, 3.8, 3.2, 4.4, 5.0, 1.1]]:
							b(wool, W * 0.5 + 0.2, leg + 1.0 + q[1], q[2], q[5], q[3], q[4], HIPS, TW))
		"pig":
			b(flat(p[1]), 0.3, back - 4.0, z - 0.8, 1.3, 1.3, 2.0, TAIL)
			b(flat(p[1]), -0.5, back - 3.4, z - 1.8, 1.8, 2.2, 1.2, TAIL2)
			if alien:
				var n := 0
				for q in [[0, 0.0, -5.0, 8, 2.2, 5], [0, 0.6, -0.4, 9, 3.0, 5.4], [0, 0.2, 4.0, 7, 2.4, 4.4], [4.4, -3.6, -5.4, 4, 3.4, 4.6], [4.8, -3.0, 0.0, 4.4, 4.0, 5.0], [4.2, -6.6, -2.2, 4.4, 3.4, 4.4], [4.6, -5.6, 4.0, 4.2, 4.2, 4.2]]:
					n += 1
					s.only = 1 if n > 5 else 0
					b(coat([p[0], p[2], p[0].lightened(0.1)][n % 3], {"grain": "rock", "tone": 0.08}), q[0], back + q[1] - (0.8 if q[0] == 0 else 0.0), q[2], q[3], q[4], q[5], CHEST if q[2] > 1 else HIPS, TW if q[0] else {})
				s.only = 0
		"horse":
			var hair := coat(p[1], {"tone": 0.1})
			b(hair, 0, back - 6.0, z - 1.0, 2.8, 6.0, 2.6, TAIL)
			b(hair, 0, back - 12.0, z - 1.6, 3.2, 7.0, 2.8, TAIL2)
		"deer", "reindeer", "goat":
			b(flat(p[1] if like != "goat" else c), 0, back - 2.6, z - 0.9, 2.6, 2.8, 2.0, TAIL)
			if like == "reindeer": b(coat(p[1]), 0, leg + 2.6, L * 0.5 + 0.6, 4.4, 5.6, 1.4, CHEST)
			if like == "goat":
				b(coat(c.darkened(0.05)), 0, leg - 1.2, 0, W - 1.4, 1.8, L - 3.0, HIPS)
				if alien: for q in [[0, 0, -4.4, 6, 1.6, 5], [0, 0, 1.6, 6.6, 2.0, 5]]: b(coat(p[1], {"grain": "rock", "tone": 0.08}), q[0], back - 0.6, q[2], q[3], q[4], q[5], HIPS if q[2] < 0 else CHEST)
		"rabbit": b(flat(c.lightened(0.4)), 0, leg + 2.4, z - 0.9, 3.4, 3.4, 2.4, TAIL)
		"fox":
			var st := coat(c); var tip := flat(p[1])
			if alien: st = glow(p[0], 0.5); tip = glow(p[1], 0.7)
			b(st, 0, back - 4.4, z - 1.6, 3.4, 3.4, 4.0, TAIL, {"turn": Vector3(-0.35, 0, 0)})
			b(st, 0, back - 8.1, z - 5.2, 6.0, 6.0, 5.8, TAIL2, {"turn": Vector3(-0.35, 0, 0)})
			b(tip, 0, back - 8.8, z - 9.0, 4.4, 4.4, 3.8, TAIL2, {"turn": Vector3(-0.35, 0, 0)})
			if alien: for q in [[-3.0, 3.0], [1.6, 4.0], [5.0, 2.6]]: b(glow(p[1], 0.8), 0, back - 0.6, q[0], 2.0, q[1], 2.4, HIPS if q[0] < 1.0 else CHEST, {"turn": Vector3(-0.4, 0, 0)})
		"wolf":
			b(coat(p[2].lerp(c, 0.5)), 0, back - 5.0, z - 1.4, 3.0, 3.2, 4.0, TAIL, {"turn": Vector3(-0.7, 0, 0)})
			b(coat(c, {"base": p[1], "base1": 0.4}), 0, back - 9.8, z - 3.8, 4.4, 4.4, 6.2, TAIL2, {"turn": Vector3(-0.9, 0, 0)})
		"brown_bear", "polar_bear", "panda":
			b(flat(c), 0, back - 5.0, z - 0.7, 3.4, 3.0, 2.0, TAIL)
			if like == "brown_bear": b(coat(c.lightened(0.07)), 0, back - 0.6, 5.0, 10.0, 3.2, 8.0, CHEST)
			else: b(coat(c), 0, back - 0.6, -2.0 if like == "polar_bear" else -1.4, W - 3.4, 1.5, L * 0.6, HIPS)
			if like == "polar_bear": b(coat(c), 0, back - 0.2, 5.6, W - 3.8, 1.8, 8.6, CHEST)
		"lion":
			b(flat(c), 0, back - 7.4, z - 0.8, 1.5, 7.2, 1.5, TAIL)
			b(flat(c), 0, back - 11.4, z - 1.0, 1.4, 5.0, 1.4, TAIL2)
			b(flat(p[1]), 0, back - 13.0, z - 1.0, 2.8, 3.2, 2.6, TAIL2)
		"jaguar":
			var st := coat(c, {"bands": [[0.3, 0.42, p[1]], [0.66, 0.78, p[1]]]})
			b(st, 0, back - 4.0, z - 3.0, 1.9, 1.9, 7.0, TAIL, {"turn": Vector3(-0.6, 0, 0)})
			b(coat(c, {"base": p[1], "base1": 0.3, "bands": [[0.55, 0.7, p[1]]]}), 0, back - 5.6, z - 8.2, 1.9, 1.9, 6.4, TAIL2, {"turn": Vector3(0.35, 0, 0)})
		"camel":
			b(flat(p[1]), 0, back - 8.0, z - 0.6, 1.5, 7.0, 1.3, TAIL)
			b(flat(p[1].darkened(0.15)), 0, back - 10.6, z - 0.6, 2.2, 3.0, 1.9, TAIL2)
			taper(coat(c.lightened(0.04)), [[0, back + 0.4, -8.0, W - 2.4, 2.0, HIPS], [0, back + 1.8, -4.4, W - 3.2, 6.4, HIPS], [0, back + 1.8, 0.4, W - 3.2, 6.4, HIPS], [0, back + 0.4, 4.6, W - 2.4, 2.0, HIPS]])
			taper(coat(c), [[0, leg + 5.4, L * 0.5 - 1.0, 6.4, 8.0, CHEST], [0, leg + 4.2, L * 0.5 + 5.6, 5.4, 5.6, CHEST]], {"caps": "end"})
		"elephant":
			b(flat(c.darkened(0.08)), 0, back - 11.0, z - 0.6, 1.6, 9.0, 1.3, TAIL)
			b(flat(p[1].darkened(0.3)), 0, back - 14.0, z - 0.6, 2.2, 3.6, 1.9, TAIL2)
			b(coat(c), 0, back - 0.6, -1.4, W - 5.0, 1.6, L * 0.66, HIPS)
		"giraffe":
			b(flat(c), 0, back - 9.0, z - 0.6, 1.2, 8.4, 1.1, TAIL)
			b(flat(p[3]), 0, back - 12.4, z - 0.6, 1.9, 4.0, 1.7, TAIL2)
			var a := Vector3(0, 27, 4.2); var e := Vector3(0, 46, 11.6)
			taper(coat(p[3], {"tone": 0.1}), [[0, a.y, a.z, 1.4, 2.4, NECK], [0, e.y, e.z, 1.4, 2.0, NECK]])

# ------------------------------------------------------------------ birds
enum {B_BODY, B_NECK, B_HEAD, B_EYES, B_TAIL, B_WING, B_WINGL, B_TIP, B_TIPL, B_LEG, B_LEGL, B_FOOT, B_FOOTL, B_BEAK}
func _bird() -> void:
	plan = "bird"
	s.first_twin = B_WING
	var id: String = k.id
	var duck := id == "duck"
	var hen := id == "crest_hen"
	_scale(17.0 if duck else 18.0)
	var c := p[0] as Color
	var leg := 4.4 if not duck else 3.6
	var y := leg
	var head := Vector3(0, y + 7.6, 4.2)
	bones([[Vector3(0, y + 3.0, 0), -1], [Vector3(0, y + 4.0, 3.0), B_BODY], [head, B_NECK], [Vector3(0, y + 10.6, 6.0), B_HEAD], [Vector3(0, y + 4.4, -4.6), B_BODY]])
	pair(Vector3(3.8, y + 5.6, 1.2), B_BODY)
	pair(Vector3(4.2, y + 4.0, -2.4), B_WING, 1)
	pair(Vector3(1.9, leg + 0.6, 0.4), B_BODY)
	pair(Vector3(1.9, 0.9, 0.4), B_LEG, 1)
	bones([[Vector3(0, y + 9.5, 6.2), B_HEAD]])
	info = {"leg": leg * px, "fly": false, "duck": duck, "nape": rest[B_HEAD], "chest": rest[B_NECK], "size": k.size[1]}
	var plume := coat(c, {"tone": 0.04})
	var deep := coat(c.darkened(0.1), {"tone": 0.03})
	var hc: Color = p[3] if duck and p[3] != p[1].darkened(0.12) else c
	var drake := hc != c
	var bill := flat(p[2])
	var high := {"up": Vector3.BACK}
	var rows := [[0, y + 4.6, -5.8, 3.4, 2.8, B_BODY], [0, y + 3.8, -3.8, 6.2, 5.4, B_BODY], [0, y + 3.2, -0.4, 7.8, 7.0, B_BODY], [0, y + 3.2, 3.0, 7.4, 6.8, B_BODY], [0, y + 4.2, 5.8, 5.0, 5.0, B_BODY]]
	taper(plume, rows, {"bev": 0.3})
	taper(plume, [[0, y + 3.8, 3.2, 6.0, 5.6, B_NECK], [0, y + 6.6, 3.8, 5.0, 5.0, B_NECK], [0, y + 9.0, 4.2, 4.4, 4.4, B_NECK]], high.merged({"caps": "none"}))
	taper(coat(hc, {"tone": 0.03}), [[0, y + 10.5, 1.4, 4.4, 4.6, B_HEAD], [0, y + 10.7, 2.8, 5.8, 6.0, B_HEAD], [0, y + 10.7, 6.0, 5.6, 5.8, B_HEAD], [0, y + 10.4, 7.2, 4.4, 4.4, B_HEAD]])
	eyes("s", 3.02, y + 11.0, 4.9, 2.3, 2.3, B_EYES)
	detail(func() -> void:
		plate(deep, rows, "t", 1.6, -3.0, -0.6, 0.6, 0.5, 0.3)
		plate(coat(c.darkened(0.15), {"tone": 0.03}), rows, "t", -2.4, -5.4, -0.56, 0.56, 0.5, 0.2)
		b(coat(c.lightened(0.12), {"tone": 0.02}), 0, y + 1.2, 4.8, 4.8, 4.4, 2.4, B_BODY) # breast
		if not duck: taper(deep, [[0, y + 4.6, 3.4, 6.8, 6.6, B_NECK], [0, y + 7.0, 3.9, 5.2, 5.2, B_NECK]], high) # the collar of long feathers
		if drake: b(flat(WHITE), 0, y + 7.0, 4.0, 5.2, 0.9, 5.2, B_NECK)
		b(flat(hc.darkened(0.12)), 2.9, y + 12.3, 5.0, 0.7, 0.7, 3.2, B_HEAD, TW)
	)
	if duck: # broad and flat, turned up at the end
		taper(bill, [[0, y + 10.0, 6.8, 3.4, 2.4, B_HEAD], [0, y + 9.6, 8.8, 4.0, 1.4, B_HEAD], [0, y + 9.7, 11.2, 4.4, 0.9, B_HEAD]], {"caps": "end"})
		taper(flat(p[2].darkened(0.14)), [[0, y + 9.0, 6.6, 3.2, 0.9, B_BEAK], [0, y + 8.9, 10.6, 3.6, 0.7, B_BEAK]])
		detail(func() -> void: b(flat(p[2].darkened(0.45)), 0.8, y + 10.0, 8.6, 0.5, 0.5, 0.9, B_HEAD, TW))
	else:
		taper(bill, [[0, y + 10.5, 6.8, 3.0, 2.2, B_HEAD], [0, y + 10.1, 8.6, 2.2, 1.6, B_HEAD], [0, y + 9.4, 9.9, 1.0, 1.0, B_HEAD]], {"caps": "end"})
		taper(flat(p[2].darkened(0.14)), [[0, y + 9.0, 6.6, 2.4, 0.9, B_BEAK], [0, y + 8.9, 8.8, 1.3, 0.7, B_BEAK]])
		var red := flat(p[3] if hen else p[1])
		b(red, 0.75, y + 6.8, 7.0, 1.3, 2.3, 1.3, B_BEAK, TW)
		detail(func() -> void: b(red, 2.85, y + 8.9, 3.9, 0.6, 1.6, 1.6, B_HEAD, TW))
		if hen: # a crest like a fan of flames
			for q in [[-1.6, 3.2, -0.55], [0.4, 4.4, -0.2], [2.4, 3.6, 0.2]]: b(glow(p[1], 0.25), 0, y + 13.2, 3.2 + q[0], 1.6, q[1], 1.6, B_HEAD, {"turn": Vector3(q[2], 0, 0)})
		else: # the comb: five points
			for q in [[1.4, 1.5, -0.4], [2.9, 2.5, -0.2], [4.4, 3.0, 0.0], [5.8, 2.4, 0.15]]: taper(red, [[0, y + 13.0, q[0], 1.5, 1.6, B_HEAD], [0, y + 13.2 + q[1], q[0] + q[2] * 2.0, 1.0, 0.8, B_HEAD]], high.merged({"caps": "end"}))
	# tail
	var tail := coat(c.darkened(0.04) if not duck or not drake else p[0].darkened(0.1), {"tone": 0.0})
	if duck:
		b(tail, 0, y + 4.2, -6.0, 4.4, 2.6, 3.4, B_TAIL)
		b(tail, 0, y + 5.4, -7.6, 3.2, 2.0, 2.0, B_TAIL)
		detail(func() -> void: b(flat(hc if drake else c), 0, y + 7.0, -6.9, 1.4, 1.8, 1.4, B_TAIL, {"turn": Vector3(0.5, 0, 0)}))
	else:
		b(tail, 0, y + 4.0, -5.8, 4.2, 4.0, 2.8, B_TAIL)
		b(tail, 0, y + 6.0, -7.2, 3.4, 4.4, 2.2, B_TAIL, {"turn": Vector3(-0.2, 0, 0)})
		detail(func() -> void: # feathers that arch over and hang
			var arch := coat(c.darkened(0.14), {"tone": 0.02})
			b(arch, 1.7, y + 4.8, -6.8, 0.9, 5.4, 2.2, B_TAIL, {"twin": 1, "turn": Vector3(-0.3, 0, -0.2)})
			b(arch, 0, y + 9.0, -9.0, 1.6, 1.4, 3.4, B_TAIL, {"turn": Vector3(-0.35, 0, 0)})
			b(arch, 1.1, y + 6.4, -10.2, 0.9, 3.4, 1.4, B_TAIL, {"twin": 1, "turn": Vector3(0.25, 0, -0.1)}))
	# wings: shoulder, then longer feathers under it
	var quill := coat(c.darkened(0.07), {"tone": 0.0})
	b(quill, 4.0, y + 1.9, -0.4, 1.1, 4.0, 6.2, B_WING, TW)
	detail(func() -> void:
		b(coat(c.lightened(0.06), {"tone": 0.03}), 4.4, y + 3.7, 0.7, 1.1, 2.8, 5.2, B_WING, TW)
		for i in 3: b(coat(c.darkened(0.12 + i * 0.05), {"tone": 0.0}), 4.0 - i * 0.12, y + 4.0 - i * 1.15, -3.9 - i * 0.2, 0.8, 1.2, 3.8 - i * 0.7, B_WING, {"twin": 1, "turn": Vector3(-0.12 * i, 0, 0)})
		if drake: b(flat(Color("#4c78c8")), 4.65, y + 2.7, -1.6, 0.5, 1.2, 2.6, B_WING, TW))
	afar(func() -> void: b(quill, 3.9, y + 2.6, -3.6, 1.0, 3.0, 2.4, B_WING, TW))
	detail(func() -> void: taper(plume, [[1.9, leg + 1.6, 0.4, 3.0, 3.8, B_LEG], [1.9, leg - 1.0, 0.4, 1.8, 2.0, B_LEG]], {"twin": 1, "up": Vector3.BACK, "caps": "end"}))
	b(bill, 1.9, 0.6, 0.4, 1.0, leg, 1.0, B_LEG, TW)
	if duck: taper(bill, [[1.9, 0.4, -0.6, 1.4, 0.8, B_FOOT], [2.1, 0.3, 3.2, 4.2, 0.6, B_FOOT]], {"twin": 1}) # webbed
	else:
		afar(func() -> void: b(bill, 1.9, 0, 1.2, 3.0, 0.7, 3.6, B_FOOT, TW))
		detail(func() -> void:
			for i in 3: b(bill, 1.9 + (i - 1) * 1.05, 0, 1.9, 0.85, 0.8, 3.2, B_FOOT, {"twin": 1, "turn": Vector3(0, (i - 1) * 0.35, 0)})
			b(bill, 1.9, 0, -0.9, 0.8, 0.7, 1.6, B_FOOT, TW))

func _parrot() -> void:
	plan = "bird"
	s.first_twin = B_WING
	_scale(18.0)
	var c := p[0] as Color
	bones([[Vector3(0, 8, 0), -1], [Vector3(0, 10, 3.0), B_BODY], [Vector3(0, 11, 4.4), B_NECK], [Vector3(0, 14.6, 6.4), B_HEAD], [Vector3(0, 6.6, -4.4), B_BODY]])
	pair(Vector3(3.0, 10.0, 1.4), B_BODY)
	pair(Vector3(9.6, 10.0, 1.0), B_WING, 1)
	pair(Vector3(1.6, 5.4, -1.0), B_BODY)
	pair(Vector3(1.6, 3.6, -1.0), B_LEG, 1)
	bones([[Vector3(0, 12.6, 7.4), B_HEAD]])
	info = {"leg": 3.0 * px, "fly": true, "duck": false, "nape": rest[B_HEAD], "chest": rest[B_NECK], "size": k.size[1]}
	var rows := [[0, 6.8, -5.0, 3.6, 3.2, B_BODY], [0, 7.4, -1.6, 6.2, 5.8, B_BODY], [0, 8.6, 1.8, 6.8, 6.8, B_BODY], [0, 10.0, 4.6, 5.4, 5.6, B_BODY]]
	taper(coat(c, {"under": p[1], "low": 0.4, "tone": 0.04}), rows, {"bev": 0.3})
	b(flat(p[2]), 0, 4.6, -2.6, 5.0, 2.6, 4.4, B_BODY)
	b(flat(p[1]), 0, 7.4, 4.0, 5.2, 4.6, 2.4, B_BODY)
	taper(flat(c, {"tone": 0.04}), [[0, 14.0, 1.0, 5.4, 5.4, B_HEAD], [0, 14.3, 2.8, 6.6, 7.0, B_HEAD], [0, 14.1, 6.4, 6.4, 6.6, B_HEAD], [0, 13.8, 7.6, 5.0, 5.0, B_HEAD]])
	b(flat(WHITE), 0, 11.6, 5.2, 6.9, 4.4, 3.4, B_HEAD)
	eyes("s", 3.57, 14.4, 5.2, 2.0, 2.2, B_EYES, {"white": 0.2})
	# a hooked beak
	if k.id == "lightwing": # a finch: a small beak, a crown of light, ribbons at the tail
		taper(flat(p[1]), [[0, 13.6, 7.0, 2.8, 2.6, B_HEAD], [0, 13.2, 10.2, 0.7, 0.8, B_HEAD]], {"caps": "end"})
		s.only = 1
		taper(glow(p[1], 0.5, {"tone": 0.0}), [[0, 17.4, 4.6, 1.6, 1.2, B_HEAD], [0, 19.4, 1.6, 1.2, 1.0, B_HEAD], [0, 19.8, -1.4, 0.4, 0.4, B_HEAD]], {"caps": "end"})
		taper(glow(p[1], 0.4, {"tone": 0.0}), [[1.2, 5.4, -12.0, 1.1, 0.6, B_TAIL], [2.2, 4.6, -18.0, 0.9, 0.5, B_TAIL], [2.0, 5.2, -23.0, 0.4, 0.3, B_TAIL]], TW)
		s.only = 0
	else: taper(flat(p[1]), [[0, 14.4, 7.0, 3.8, 3.6, B_HEAD], [0, 14.0, 9.2, 3.0, 3.2, B_HEAD], [0, 12.8, 10.8, 2.0, 2.4, B_HEAD], [0, 11.2, 11.0, 0.9, 1.2, B_HEAD]], {"caps": "end"})
	if k.id == "lightwing": taper(flat(p[1].darkened(0.15)), [[0, 12.4, 6.8, 2.2, 1.2, B_BEAK], [0, 12.4, 9.4, 0.7, 0.6, B_BEAK]])
	else: taper(flat(DARK), [[0, 12.0, 6.8, 3.0, 2.0, B_BEAK], [0, 11.6, 9.6, 1.8, 1.2, B_BEAK]])
	detail(func() -> void:
		plate(coat(c.darkened(0.1), {"tone": 0.03}), rows, "t", 3.4, -0.6, -0.6, 0.6, 0.5, 0.3)
		plate(coat(p[3], {"tone": 0.03}), rows, "t", 0.0, -4.6, -0.6, 0.6, 0.5, 0.2)
		for i in 3: b(flat(c.darkened(0.2)), 3.5, 12.4 + i * 0.75, 6.0 - i * 0.2, 0.3, 0.3, 1.8, B_HEAD, TW) # fine lines on the cheek
		for i in 3: b(flat(c.darkened(0.06 * i)), 0, 16.6 - i * 0.6, 3.6 - i * 1.5, 2.6 - i * 0.4, 1.2, 3.0, B_HEAD, {"turn": Vector3(0.35 + i * 0.25, 0, 0)}) # crest
		if k.id != "lightwing": b(flat(p[1].darkened(0.35)), 0.9, 15.4, 9.0, 0.5, 0.5, 0.6, B_HEAD, TW)
	)
	# tail: long feathers in the middle, shorter ones beside them
	b(coat(c), 0, 5.8, -6.8, 3.4, 1.4, 6.0, B_TAIL)
	b(flat(p[3]), 0, 5.4, -12.4, 1.8, 1.1, 8.4, B_TAIL)
	detail(func() -> void:
		b(flat(c.darkened(0.08)), 1.5, 5.3, -10.4, 1.2, 0.9, 6.4, B_TAIL, {"twin": 1, "turn": Vector3(0, 0.1, 0)})
		b(flat(p[1]), 2.3, 5.2, -8.4, 1.0, 0.8, 4.4, B_TAIL, {"twin": 1, "turn": Vector3(0, 0.2, 0)}))
	# wings: three layers above each other, the last feathers spread like fingers
	b(coat(c), 6.2, 9.6, 1.0, 7.0, 1.2, 5.6, B_WING, TW)
	b(flat(p[1]), 6.4, 9.2, -1.4, 6.6, 0.9, 3.6, B_WING, TW)
	b(coat(p[3], {"tone": 0.05}), 12.0, 9.5, 0.6, 5.6, 1.0, 4.6, B_TIP, TW)
	detail(func() -> void:
		b(coat(p[3], {"tone": 0.04}), 6.2, 8.8, -3.4, 6.4, 0.7, 3.0, B_WING, TW)
		b(coat(c.lightened(0.08), {"tone": 0.03}), 5.6, 10.6, 2.0, 5.6, 0.7, 2.8, B_WING, TW)
		for i in 4: b(flat(p[3].darkened(0.04 + i * 0.05)), 16.0 - i * 0.9, 9.3 - i * 0.12, 1.6 - i * 1.5, 4.6 - i * 0.5, 0.7, 1.2, B_TIP, {"twin": 1, "turn": Vector3(0, 0.12 + i * 0.26, 0)}))
	afar(func() -> void: b(coat(p[3], {"tone": 0.0}), 16.4, 9.4, -0.6, 2.6, 0.9, 3.4, B_TIP, TW))
	b(flat(Color("#5a5560")), 1.6, 2.6, -1.2, 1.1, 2.6, 1.1, B_LEG, TW)
	b(flat(Color("#5a5560")), 1.6, 2.0, -0.8, 1.8, 0.8, 2.6, B_FOOT, TW)

# ------------------------------------------------------------------ on two legs
enum {P_BODY, P_HEAD, P_EYES, P_TAIL, P_WING, P_WINGL, P_LEG, P_LEGL, P_BEAK}
func _penguin() -> void:
	plan = "penguin"
	s.first_twin = P_WING
	_scale(23.0)
	bones([[Vector3(0, 2.6, 0), -1], [Vector3(0, 15.4, 0), P_BODY], [Vector3(0, 19.4, 3.0), P_HEAD], [Vector3(0, 3.0, -4.4), P_BODY]])
	pair(Vector3(5.0, 13.6, 0), P_BODY)
	pair(Vector3(2.4, 2.0, 0), P_BODY)
	bones([[Vector3(0, 17.8, 3.6), P_HEAD]])
	info = {"leg": 3.0 * px, "size": k.size[1]}
	var up_ := {"up": Vector3.BACK}
	var c := p[0] as Color
	var skin := coat(c, {"tone": 0.04})
	taper(skin, [[0, 1.2, -0.2, 7.6, 6.6, P_BODY], [0, 3.6, 0, 10.6, 9.2, P_BODY], [0, 8.4, 0.2, 11.0, 9.6, P_BODY], [0, 13.0, 0, 9.4, 8.2, P_BODY], [0, 16.0, 0, 7.0, 6.4, P_BODY]], up_.merged({"bev": 0.3}))
	taper(flat(p[1]), [[0, 1.6, 2.2, 5.6, 3.4, P_BODY], [0, 4.0, 3.2, 7.6, 4.2, P_BODY], [0, 8.4, 3.5, 7.8, 4.2, P_BODY], [0, 13.4, 2.6, 6.0, 3.6, P_BODY]], up_)
	b(flat(p[2]), 0, 12.8, 3.4, 5.8, 1.8, 1.8, P_BODY)
	taper(coat(c, {"tone": 0.03}), [[0, 15.0, 0.2, 7.2, 7.0, P_HEAD], [0, 17.4, 0.3, 7.8, 7.6, P_HEAD], [0, 20.6, 0.3, 7.6, 7.4, P_HEAD], [0, 23.0, 0.0, 4.8, 4.8, P_HEAD]], up_)
	b(flat(p[1]), 0, 16.4, 1.7, 8.1, 4.6, 3.6, P_HEAD)
	b(flat(p[3]), 0, 16.2, 3.4, 5.0, 5.6, 1.7, P_HEAD)
	eyes("s", 4.12, 19.2, 1.9, 1.5, 1.7, P_EYES, {"white": 0.0})
	taper(flat(p[2]), [[0, 18.6, 3.6, 2.8, 1.8, P_HEAD], [0, 18.3, 6.2, 2.0, 1.4, P_HEAD], [0, 17.7, 8.0, 1.0, 0.8, P_HEAD]], {"caps": "end"})
	taper(flat(p[2].darkened(0.18)), [[0, 17.4, 3.6, 2.4, 0.8, P_BEAK], [0, 17.3, 7.0, 1.2, 0.6, P_BEAK]])
	var wing := coat(c.darkened(0.08), {"tone": 0.0})
	taper(wing, [[5.5, 14.2, 0.2, 1.5, 3.4, P_WING], [6.0, 10.0, -0.2, 1.4, 5.0, P_WING], [5.9, 4.6, -1.0, 0.9, 2.8, P_WING]], {"twin": 1, "up": Vector3.BACK})
	b(wing, 0, 1.0, -4.8, 4.0, 2.2, 2.4, P_TAIL)
	detail(func() -> void:
		taper(flat(p[1]), [[5.0, 12.4, -0.1, 1.0, 2.4, P_WING], [5.4, 9.8, -0.3, 1.0, 3.6, P_WING], [5.4, 5.6, -0.9, 0.8, 1.8, P_WING]], {"twin": 1, "up": Vector3.BACK}) # pale inside
		b(coat(c.lightened(0.1), {"tone": 0.02}), 6.5, 8.6, 0.2, 0.6, 4.8, 3.0, P_WING, TW)
		taper(coat(c.lightened(0.09), {"tone": 0.03}), [[0, 5.0, -4.4, 6.4, 1.6, P_BODY], [0, 9.0, -4.6, 7.2, 1.4, P_BODY], [0, 14.0, -3.8, 5.0, 1.2, P_BODY]], up_) # the back
		b(flat(p[2].lightened(0.1)), 3.9, 16.2, 0.4, 0.7, 2.4, 1.8, P_HEAD, TW) # the patch behind the cheek
		b(flat(c.darkened(0.2)), 3.7, 20.6, 1.8, 1.0, 0.8, 3.0, P_HEAD, TW)
		b(coat(c.darkened(0.16)), 0, 0.6, -6.0, 2.4, 1.2, 3.0, P_TAIL)
		for i in 3: b(flat(p[2]), 2.5 + (i - 1) * 1.2, 0, 3.6, 0.9, 1.0, 2.8, P_LEG, {"twin": 1, "turn": Vector3(0, (i - 1) * 0.2, 0)}))
	b(flat(p[2]), 2.5, 0, 0.8, 3.4, 1.4, 4.0, P_LEG, TW)

enum {K_HIPS, K_CHEST, K_HEAD, K_EYES, K_TAIL, K_TAIL2, K_EAR, K_EARL, K_ARM, K_ARML, K_LEG, K_LEGL, K_SHIN, K_SHINL, K_FOOT, K_FOOTL, K_HAND, K_HANDL, K_JAW}
func _kangaroo() -> void:
	plan = "hopper"
	s.first_twin = K_EAR
	_scale(27.0)
	var c := p[0] as Color
	bones([[Vector3(0, 9.6, -2.0), -1], [Vector3(0, 13.0, 0.4), K_HIPS], [Vector3(0, 20.4, 3.4), K_CHEST], [Vector3(0, 24.4, 7.0), K_HEAD], [Vector3(0, 8.0, -6.0), K_HIPS], [Vector3(0, 3.4, -12.0), K_TAIL]])
	pair(Vector3(1.8, 26.6, 3.4), K_HEAD)
	pair(Vector3(3.2, 17.2, 3.4), K_CHEST)
	pair(Vector3(3.8, 9.6, -1.6), K_HIPS)
	pair(Vector3(4.2, 5.4, 2.4), K_LEG, 1)
	pair(Vector3(4.2, 1.6, -2.4), K_SHIN, 1)
	pair(Vector3(3.8, 13.4, 4.2), K_ARM, 1)
	bones([[Vector3(0, 21.6, 7.0), K_HEAD]])
	info = {"leg": 9.6 * px, "size": k.size[1]}
	var pale := {"under": p[1], "low": 0.28}
	var hips := [[0, 8.2, -7.0, 5.0, 5.4, K_HIPS], [0, 9.2, -4.0, 8.4, 8.6, K_HIPS], [0, 10.4, -1.0, 9.2, 9.6, K_HIPS], [0, 13.4, 2.0, 7.0, 7.4, K_HIPS]]
	taper(coat(c, pale), hips, {"bev": 0.25})
	taper(coat(c, pale), [[0, 11.8, 0.0, 6.8, 7.2, K_CHEST], [0, 16.4, 2.4, 6.8, 6.6, K_CHEST], [0, 19.6, 3.4, 4.8, 5.0, K_CHEST], [0, 22.0, 4.0, 4.0, 4.4, K_CHEST]], {"caps": "none"})
	taper(coat(c), [[0, 23.6, 2.4, 4.6, 5.2, K_HEAD], [0, 23.8, 4.0, 5.8, 6.2, K_HEAD], [0, 23.4, 7.4, 5.2, 5.4, K_HEAD], [0, 22.8, 8.6, 4.2, 4.0, K_HEAD]])
	taper(flat(p[1], {"fine": 2.0, "marks": [["e", 0.8, -1.5, -0.8, 0, DARK], ["t", 0, 0, 1.6, 0, c]]}), [[0, 22.8, 8.0, 4.0, 3.4, K_HEAD], [0, 22.2, 11.6, 3.2, 2.6, K_HEAD]], {"caps": "end"})
	eyes("s", 2.92, 24.4, 6.2, 2.0, 2.0, K_EYES)
	taper(flat(c, {"fine": 2.0, "marks": [["t", 0.6, 0.6, -0.6, -0.8, p[2]]]}), [[1.9, 25.8, 3.6, 1.9, 1.3, K_EAR], [2.6, 28.6, 3.4, 2.6, 1.2, K_EAR], [3.2, 31.4, 3.0, 1.2, 0.8, K_EAR]], {"twin": 1, "up": Vector3.BACK, "caps": "end"})
	taper(coat(c), [[0, 8.0, -5.6, 5.0, 5.4, K_TAIL], [0, 3.4, -12.2, 3.4, 3.6, K_TAIL]])
	taper(coat(c, {"tip": p[2], "tip0": 0.7}), [[0, 3.6, -11.4, 3.2, 3.2, K_TAIL2], [0, 1.6, -16.0, 2.6, 2.6, K_TAIL2], [0, 1.4, -20.0, 1.6, 1.6, K_TAIL2]])
	taper(coat(c), [[3.4, 18.2, 3.0, 2.2, 3.0, K_ARM], [3.8, 13.0, 4.2, 1.7, 1.9, K_ARM]], {"twin": 1, "up": Vector3.BACK, "caps": "start"})
	taper(flat(c.darkened(0.08)), [[3.8, 13.8, 3.9, 1.6, 1.8, K_HAND], [3.6, 10.8, 6.2, 1.4, 1.5, K_HAND]], {"twin": 1, "up": Vector3.BACK, "caps": "end"})
	b(flat(p[2]), 3.6, 9.4, 6.6, 1.8, 1.8, 2.0, K_HAND, TW)
	taper(coat(c.lightened(0.05)), [[4.0, 11.0, -4.4, 3.2, 6.4, K_LEG], [4.4, 9.8, -1.6, 4.4, 8.4, K_LEG], [4.2, 6.2, 2.8, 3.0, 4.4, K_LEG]], {"twin": 1})
	taper(coat(c.darkened(0.05)), [[4.2, 5.6, 2.4, 2.6, 2.8, K_SHIN], [4.2, 1.8, -2.8, 2.0, 2.2, K_SHIN]], {"twin": 1})
	taper(flat(c.darkened(0.12), {"tip": p[2], "tip0": 0.72}), [[4.2, 1.1, -3.6, 1.8, 2.0, K_FOOT], [4.2, 0.9, 6.6, 2.8, 1.6, K_FOOT]], {"twin": 1})
	detail(func() -> void:
		plate(coat(c.darkened(0.12), {"tone": 0.03}), hips, "t", 1.4, -3.0, -0.5, 0.5, 0.5, 0.4)
		plate(coat(c.darkened(0.16), {"tone": 0.03}), hips, "t", -2.4, -6.6, -0.5, 0.5, 0.5, 0.2)
		b(flat(p[1].darkened(0.05)), 0, 7.4, 3.2, 5.4, 4.6, 1.6, K_HIPS, {"turn": Vector3(0.35, 0, 0)}) # the pouch and its edge
		b(flat(c.darkened(0.1)), 0, 11.6, 4.7, 5.0, 0.9, 1.0, K_HIPS, {"turn": Vector3(0.35, 0, 0)})
		b(flat(p[1]), 0, 14.2, 4.7, 4.4, 5.2, 1.2, K_CHEST, {"turn": Vector3(-0.3, 0, 0)})
		b(flat(c.darkened(0.16)), 2.75, 25.6, 6.2, 0.9, 0.7, 2.8, K_HEAD, TW) # brows
		b(flat(c.lightened(0.08)), 2.6, 21.6, 5.4, 0.7, 2.2, 3.4, K_HEAD, TW)
		taper(flat(p[1].darkened(0.1)), [[0, 21.0, 6.4, 3.0, 1.2, K_JAW], [0, 20.7, 11.0, 2.4, 1.0, K_JAW]])
		for i in 2: b(flat(DARK.lerp(p[2], 0.5)), 3.2 + i * 0.9, 8.8, 7.2, 0.5, 1.2, 0.7, K_HAND, TW)
		b(flat(p[2].darkened(0.25)), 4.2, 0, 7.2, 1.0, 1.0, 1.8, K_FOOT, TW)
		b(flat(p[2].darkened(0.25)), 5.3, 0, 6.2, 0.7, 0.8, 1.6, K_FOOT, TW)
	)

enum {G_BODY, G_EYES, G_ARM, G_ARML, G_LEG, G_LEGL, G_SHIN, G_SHINL, G_SAC}
func _frog() -> void:
	plan = "frog"
	s.first_twin = G_ARM
	_scale(15.0)
	var c := p[0] as Color
	bones([[Vector3(0, 3.6, -2.0), -1], [Vector3(0, 12.0, 2.4), G_BODY]])
	pair(Vector3(4.0, 5.0, 3.0), G_BODY)
	pair(Vector3(4.6, 3.6, -3.6), G_BODY)
	pair(Vector3(5.6, 2.6, 0.4), G_LEG, 1)
	bones([[Vector3(0, 4.2, 4.2), G_BODY]])
	info = {"leg": 9.0 * px, "size": k.size[1]}
	var skin := coat(c, {"tone": 0.07})
	var dark := coat(p[2], {"tone": 0.05})
	var light := flat(p[1])
	# a wedge that sits up: low behind, wide in the middle, a broad mouth
	var rows := [[0, 3.6, -8.6, 4.2, 3.0, G_BODY], [0, 4.6, -5.8, 8.6, 6.4, G_BODY], [0, 6.6, -1.4, 10.4, 8.8, G_BODY], [0, 8.0, 2.4, 10.8, 7.2, G_BODY], [0, 8.2, 5.4, 9.6, 4.8, G_BODY], [0, 7.8, 6.8, 7.2, 3.0, G_BODY]]
	taper(skin, rows, {"bev": 0.25})
	taper(light, [[0, 3.0, -4.0, 6.0, 3.6, G_BODY], [0, 4.0, 0.6, 8.4, 5.0, G_BODY], [0, 5.0, 4.0, 8.0, 3.6, G_BODY]], {"skip": [Shaper.TOP]})
	taper(light, [[0, 4.6, 1.6, 7.6, 3.6, G_SAC], [0, 5.0, 5.0, 8.2, 3.2, G_SAC], [0, 6.0, 6.6, 6.6, 1.4, G_SAC]]) # throat
	detail(func() -> void: taper(coat(c.lightened(0.05), {"tone": 0.0}), [[3.3, 11.8, 0.4, 3.0, 3.0, G_BODY], [3.4, 12.2, 2.2, 3.8, 4.0, G_BODY], [3.4, 12.2, 4.3, 3.6, 3.8, G_BODY]], {"twin": 1}))
	afar(func() -> void: b(coat(c.lightened(0.05), {"tone": 0.0}), 3.4, 10.2, 2.5, 3.7, 3.9, 3.7, G_BODY, TW))
	eyes("f", 3.4, 12.3, 4.42, 2.7, 2.5, G_EYES, {"eye": Color(k.glare), "white": 0.7, "shine": [0.0, 0.0, 0.9]} if k.has("glare") else {})
	detail(func() -> void:
		b(flat(p[2].darkened(0.35)), 0, 6.7, 5.1, 9.2, 0.6, 3.0, G_BODY) # the wide mouth
		b(dark, 3.4, 13.8, 2.8, 4.0, 0.9, 3.6, G_BODY, {"twin": 1, "turn": Vector3(0.12, 0, 0)}) # lids
		plate(dark, rows, "t", 1.4, -3.0, 0.42, 0.72, 0.5, 0.4) # two ridges down the back
		plate(dark, rows, "t", -2.6, -7.6, 0.4, 0.72, 0.45, 0.2)
		plate(coat(c.lightened(0.1), {"tone": 0.03}), rows, "t", 0.6, -6.4, -0.2, 0.2, 0.35, 0.2, 2)
		for q in [[5.0, 8.0, -0.4, 1.8], [4.9, 6.2, -3.0, 1.4], [5.3, 6.4, 1.4, 1.3]]: b(dark, q[0], q[1], q[2], 0.9, q[3], q[3], G_BODY, TW)
		b(flat(DARK), 0.9, 8.9, 6.6, 0.6, 0.5, 0.7, G_BODY, TW)
	)
	taper(skin, [[4.2, 6.2, 2.6, 2.6, 3.0, G_ARM], [5.2, 3.4, 3.6, 2.0, 2.2, G_ARM], [4.8, 0.6, 4.4, 1.7, 1.8, G_ARM]], {"twin": 1, "up": Vector3.BACK, "caps": "none"})
	taper(skin, [[4.6, 3.8, -6.6, 2.6, 3.6, G_LEG], [5.6, 4.4, -3.0, 3.4, 5.0, G_LEG], [6.0, 3.4, 1.0, 2.6, 3.2, G_LEG]], {"twin": 1, "bev": 0.2})
	taper(coat(c.darkened(0.06), {"tone": 0.04}), [[6.0, 2.4, 1.0, 2.2, 2.2, G_SHIN], [6.2, 1.2, -4.0, 1.8, 1.8, G_SHIN]], {"twin": 1})
	var pad := flat(c.lightened(0.14))
	afar(func() -> void:
		b(pad, 4.8, 0, 5.2, 3.6, 1.0, 3.6, G_ARM, TW)
		b(pad, 6.4, 0, -0.4, 3.4, 1.0, 7.0, G_SHIN, TW))
	detail(func() -> void:
		for i in 3: # fingers and toes that end in round pads
			var w := (i - 1) * 0.42
			b(pad, 4.8 + (i - 1) * 1.2, 0, 5.6, 0.8, 0.7, 2.6, G_ARM, {"twin": 1, "turn": Vector3(0, w, 0)})
			b(pad, 4.8 + (i - 1) * 1.75, 0, 7.0 - absf(w), 1.3, 0.9, 1.2, G_ARM, TW)
			b(pad, 6.2 + (i - 1) * 1.0, 0, -0.8, 0.8, 0.7, 6.0, G_SHIN, {"twin": 1, "turn": Vector3(0, w * 0.8, 0)})
			b(pad, 6.2 + (i - 1) * 2.0, 0, 2.6 - absf(w), 1.4, 0.9, 1.3, G_SHIN, TW)
	)

# ------------------------------------------------------------------ crabs and turtles
enum {C_BODY, C_EYES, C_CLAW, C_CLAWL, C_PINCH, C_PINCHL, C_L1, C_L1L, C_L2, C_L2L, C_L3, C_L3L}
func _crab() -> void:
	plan = "crab"
	s.first_twin = C_CLAW
	_scale(26.0, 0)
	var c := p[0] as Color
	bones([[Vector3(0, 7.0, 0), -1], [Vector3(0, 8.6 if alien else 13.0, 5.0), C_BODY]])
	pair(Vector3(6.4, 7.6, 3.4), C_BODY)
	pair(Vector3(8.8, 7.6, 9.4), C_CLAW, 1)
	for i in 3: pair(Vector3(6.4, 6.6, 1.8 - i * 3.4), C_BODY)
	info = {"leg": 7.0 * px, "size": k.size[1]}
	var limb := flat(c.darkened(0.06) if not alien else p[2], {"tone": 0.05})
	var tip := flat(p[1] if not alien else p[2].darkened(0.12))
	var mouth := [["e", 3.0, 1.4, -3.0, 2.0, DARK.lerp(c, 0.25)]]
	var under := {"under": p[2], "low": 0.3} if alien else {}
	var rows := [[0, 7.6, -6.0, 8.0, 3.8, C_BODY], [0, 7.9, -3.0, 13.0, 6.4, C_BODY], [0, 8.0, 1.6, 14.4, 7.0, C_BODY], [0, 7.6, 5.2, 11.6, 5.4, C_BODY]]
	taper(coat(c, {"tone": 0.07, "marks": mouth, "fine": 2.0}.merged(under)), rows)
	var shell := coat(c.lightened(0.09), {"tone": 0.04})
	detail(func() -> void: # the shell: plates in the middle and on both sides, points along the edge
		plate(shell, rows, "t", 4.0, -1.0, -0.36, 0.36, 0.9, 0.6)
		plate(shell, rows, "t", -0.6, -5.0, -0.4, 0.4, 0.7, 0.3)
		plate(coat(c.darkened(0.08), {"tone": 0.04}), rows, "t", 3.4, -3.4, 0.42, 0.9, 0.5, 0.3)
		for q in [[7.0, 3.6, 0.5], [7.5, 0.6, 0.15], [6.9, -2.2, -0.2]]: b(tip, q[0], 7.6, q[1], 1.8, 1.4, 1.6, C_BODY, {"twin": 1, "turn": Vector3(0, -q[2], 0.2)})
		for i in 2: b(tip, 0.9 + i * 1.1, 5.0, 5.4, 0.7, 1.6, 0.9, C_BODY, TW) # mouth parts
	)
	if alien:
		eyes("f", 3.8, 9.0, 5.4, 2.8, 2.2, C_EYES, {"eye": Color("#ffd23c"), "white": 0.5, "shine": [0, 0, 0.6]})
		var gem := glow(p[1], 0.9)
		for q in [[-2.0, 7.0, -1.4, 3.6, 0.35, 0.3], [2.6, 5.0, -2.2, 3.0, -0.3, -0.35], [0.4, 4.0, 1.4, 2.6, 0.1, 0.1]]: b(gem, q[0], 10.6, q[2], q[3], q[1], q[3], C_BODY, {"turn": Vector3(-0.35, 0.4, q[4])})
	else:
		b(limb, 3.6, 10.6, 3.6, 1.5, 2.4, 1.5, C_BODY, TW)
		b(flat(c.lightened(0.1)), 3.8, 12.6, 3.7, 2.6, 2.6, 2.6, C_EYES, TW)
		eyes("f", 3.8, 13.9, 5.12, 2.2, 2.2, C_EYES)
	# claws: an arm in two pieces, a big hand and a finger that opens
	b(limb, 7.8, 6.6, 5.2, 2.2, 2.2, 4.8, C_CLAW, {"twin": 1, "turn": Vector3(0, 0.6, 0)})
	var hand := coat(c.lightened(0.04) if not alien else p[2], {"tone": 0.05})
	taper(hand, [[9.0, 7.9, 6.4, 2.6, 3.0, C_CLAW], [9.4, 8.2, 9.0, 4.4, 5.4, C_CLAW], [8.6, 8.2, 11.6, 3.2, 4.4, C_CLAW]], {"twin": 1})
	detail(func() -> void:
		taper(hand, [[8.2, 8.2, 11.0, 1.8, 3.6, C_CLAW], [8.0, 8.2, 14.2, 1.3, 2.2, C_CLAW], [9.0, 8.2, 16.0, 0.8, 0.9, C_CLAW]], {"twin": 1, "caps": "end"})
		taper(tip, [[10.4, 8.2, 9.8, 1.9, 3.4, C_PINCH], [11.4, 8.2, 13.2, 1.4, 2.2, C_PINCH], [10.2, 8.2, 16.0, 0.8, 0.9, C_PINCH]], {"twin": 1, "caps": "end"}))
	afar(func() -> void:
		taper(hand, [[8.1, 8.2, 11.0, 1.8, 3.4, C_CLAW], [8.7, 8.2, 15.8, 0.9, 1.2, C_CLAW]], {"twin": 1, "caps": "end"})
		taper(tip, [[10.8, 8.2, 10.0, 1.9, 3.2, C_PINCH], [10.4, 8.2, 15.8, 0.9, 1.2, C_PINCH]], {"twin": 1, "caps": "end"}))
	detail(func() -> void:
		b(tip, 9.2, 10.8, 9.0, 2.6, 0.7, 2.6, C_CLAW, TW)
		for i in 2: b(flat(WHITE.lerp(c, 0.25)), 9.1, 7.8, 12.6 + i * 1.4, 0.8, 0.8, 0.8, C_CLAW, TW))
	for i in 3:
		var z := 1.8 - i * 3.4
		var bone := C_L1 + i * 2
		var way := Vector3(cos([-0.35, 0.1, 0.6][i]), 0, -sin([-0.35, 0.1, 0.6][i]))
		var from := Vector3(5.6, 7.2, z)
		var bend: Vector3 = from + way * 5.4 + Vector3(0, 2.2, 0)
		var down: Vector3 = from + way * 8.2
		var row := func(q: Vector3, w: float) -> Array: return Shaper.at(q.x * px, q.y * px, q.z * px, px * w, px * w, bone)
		s.loft(limb, [row.call(from, 1.0), row.call(bend, 1.2)], {"twin": 1, "caps": "none"})
		s.loft(limb, [row.call(bend + Vector3(0, 0.6, 0), 1.15), row.call(Vector3(down.x, 3.4, down.z), 0.95)], {"twin": 1, "up": Vector3.BACK, "caps": "start"})
		s.loft(tip, [row.call(Vector3(down.x, 3.6, down.z), 0.9), row.call(Vector3(down.x + way.x * 0.3, 0.0, down.z + way.z * 0.3), 0.35)], {"twin": 1, "up": Vector3.BACK, "caps": "none"})

enum {T_BODY, T_HEAD, T_EYES, T_FIN, T_FINL, T_BACK, T_BACKL, T_TIP, T_TIPL}
func _turtle() -> void:
	plan = "turtle"
	s.first_twin = T_FIN
	_scale(27.0, 2)
	var c := p[0] as Color
	bones([[Vector3(0, 5.6, 0), -1], [Vector3(0, 6.0, 8.4), T_BODY], [Vector3(0, 9.4, 13.6), T_HEAD]])
	pair(Vector3(6.6, 4.4, 6.0), T_BODY)
	pair(Vector3(5.4, 4.0, -6.6), T_BODY)
	pair(Vector3(12.6, 4.2, 4.2), T_FIN, 1)
	info = {"leg": 6.0 * px, "size": k.size[1]}
	var shell := coat(c.darkened(0.2), {"tone": 0.03})
	var rows := [[0, 5.6, -11.4, 4.0, 2.4, T_BODY], [0, 6.4, -8.0, 11.0, 5.4, T_BODY], [0, 7.0, -2.0, 15.0, 7.8, T_BODY], [0, 7.0, 3.6, 14.6, 7.6, T_BODY], [0, 6.2, 8.6, 9.0, 4.8, T_BODY]]
	taper(shell, rows, {"bev": 0.34})
	afar(func() -> void: b(coat(c, {"tone": 0.0}), 0, 10.2, -1.4, 9.0, 1.4, 10.4, T_BODY))
	detail(func() -> void: # the plates of the shell, each a little apart from the next
		for i in 4: plate(coat(c.lightened([0.12, 0.04, 0.09, 0.0][i]), {"tone": 0.03}), rows, "t", [7.6, 3.6, -0.6, -4.8][i], [4.0, -0.2, -4.4, -8.4][i], -0.3, 0.3, 1.0, 0.7)
		for i in 3: plate(coat(c.lightened([0.03, 0.1, 0.02][i]), {"tone": 0.03}), rows, "t", [6.0, 1.6, -3.0][i], [2.0, -2.6, -7.4][i], 0.35, 0.68, 0.8, 0.5)
		for i in 5: plate(coat(p[1].darkened(0.12 if i % 2 else 0.24), {"tone": 0.02}), rows, "r", 7.4 - i * 3.2, 4.6 - i * 3.2, -0.35, 0.1, 0.9, 0.7) # the rim
		b(flat(p[2].darkened(0.08)), 0, 3.0, 8.6, 6.0, 1.6, 2.4, T_BODY)
	)
	b(flat(p[2]), 0, 2.6, -0.6, 10.4, 1.8, 15.0, T_BODY)
	var skin := coat(p[1], {"tone": 0.09})
	taper(skin, [[0, 6.2, 7.4, 4.4, 4.2, T_BODY], [0, 7.4, 12.0, 4.4, 4.4, T_HEAD, T_BODY, 0.4]], {"caps": "none"})
	taper(skin, [[0, 8.2, 10.4, 5.0, 5.2, T_HEAD], [0, 8.6, 12.0, 6.6, 6.6, T_HEAD], [0, 8.4, 15.2, 6.2, 6.0, T_HEAD], [0, 7.6, 17.4, 4.2, 3.6, T_HEAD]])
	taper(flat(p[1].lightened(0.15), {"fine": 2.0, "marks": [["rle", 0, 0.8, 0, 1.3, p[1].darkened(0.45)]]}), [[0, 7.4, 16.2, 4.8, 4.0, T_HEAD], [0, 6.8, 18.6, 3.0, 2.6, T_HEAD]], {"caps": "end"})
	eyes("s", 3.42, 9.2, 13.8, 2.3, 2.3, T_EYES)
	detail(func() -> void:
		b(coat(p[1].darkened(0.14), {"tone": 0.02}), 3.0, 10.6, 13.8, 1.2, 0.8, 3.4, T_HEAD, {"twin": 1, "turn": Vector3(0.08, 0, 0)}) # brows
		b(coat(p[1].darkened(0.2), {"tone": 0.03}), 0, 11.4, 13.2, 3.4, 0.7, 3.8, T_HEAD)
		b(coat(p[1].darkened(0.2), {"tone": 0.03}), 3.0, 6.0, 12.6, 0.9, 1.6, 1.8, T_HEAD, TW)
	)
	taper(skin, [[5.4, 4.6, 6.8, 5.0, 2.0, T_FIN], [9.6, 4.4, 6.4, 5.4, 1.6, T_FIN], [13.4, 4.2, 4.0, 4.6, 1.3, T_FIN]], {"twin": 1, "wing": 1, "caps": "none"})
	taper(coat(p[1].darkened(0.07)), [[12.4, 4.2, 4.6, 4.8, 1.3, T_TIP], [16.4, 4.0, 0.6, 3.4, 1.0, T_TIP], [19.0, 3.8, -3.6, 1.2, 0.7, T_TIP]], {"twin": 1, "wing": 1})
	taper(skin, [[4.6, 4.0, -6.2, 3.8, 1.8, T_BACK], [8.2, 3.8, -9.4, 3.6, 1.3, T_BACK], [10.4, 3.6, -12.0, 1.6, 0.8, T_BACK]], {"twin": 1, "wing": 1})
	detail(func() -> void:
		var spot := flat(p[1].darkened(0.26))
		for q in [[8.2, 5.1, 7.0, 1.8, T_FIN], [10.6, 5.0, 5.6, 1.5, T_FIN], [14.6, 4.7, 2.8, 1.5, T_TIP], [16.8, 4.4, 0.0, 1.1, T_TIP], [7.6, 4.3, -8.8, 1.4, T_BACK]]: b(spot, q[0], q[1], q[2], q[3], 0.35, q[3], q[4], TW)
		b(coat(p[1].darkened(0.1)), 0, 4.4, -12.2, 1.6, 1.2, 2.8, T_BODY)
	)

# ------------------------------------------------------------------ in the water
## Everything long that swims by bending: head, middle, back, tail, then fins.
enum {W_MID, W_HEAD, W_EYES, W_BACK, W_TAIL, W_FIN, W_FINL}
func _water(y: float, l: float, fin: Vector3, eye: Vector3) -> void:
	plan = "fish"
	s.first_twin = W_FIN
	bones([[Vector3(0, y, 0), -1], [Vector3(0, y, l * 0.18), W_MID], [eye, W_HEAD], [Vector3(0, y, -l * 0.1), W_MID], [Vector3(0, y, -l * 0.32), W_BACK]])
	pair(fin, W_MID)

func _fish() -> void:
	var id: String = k.id
	var like: String = k.get("variant_of", id)
	info = {"leg": 0.3, "side": true, "fast": k.size[2], "size": k.size[1]}
	var c := p[0] as Color
	if id == "angelfish":
		_scale(20.0, 2)
		_water(9.0, 20.0, Vector3(1.9, 8.6, 1.4), Vector3(0, 9.6, 6.4))
		var dark := flat(p[1])
		var fin := flat(p[2])
		# a tall thin leaf with a small pointed mouth
		var rows := [[0, 9, -8.0, 1.2, 3.2, W_TAIL], [0, 9, -5.4, 2.0, 6.0, W_BACK, W_TAIL, 0.3], [0, 9, -1.6, 3.4, 13.4, W_BACK, W_MID, 0.5], [0, 9, 1.8, 4.0, 14.6, W_MID], [0, 9, 5.0, 3.8, 11.6, W_HEAD, W_MID, 0.5], [0, 8.9, 8.0, 2.8, 6.4, W_HEAD], [0, 8.6, 10.4, 1.6, 2.6, W_HEAD]]
		taper(coat(c, {"tone": 0.03}), rows, {"bev": 0.3})
		for q in [[5.6, 1.3, W_HEAD], [1.2, 1.9, W_MID], [-3.4, 1.5, W_BACK]]: # stripes all the way around
			var r0 := along(rows, q[0] + q[1] * 0.5)
			var r1 := along(rows, q[0] - q[1] * 0.5)
			taper(dark, [[0, r0[0], q[0] + q[1] * 0.5, r0[1] + 0.35, r0[2] + 0.35, q[2]], [0, r1[0], q[0] - q[1] * 0.5, r1[1] + 0.35, r1[2] + 0.35, q[2]]], {"bev": 0.3})
		eyes("s", 1.98, 9.8, 6.7, 1.9, 1.9, W_EYES)
		for sg in [1.0, -1.0]: # sails above and below that end in long threads
			taper(fin, [[0, 9 + sg * 5.8, 1.6, 0.9, 6.6, W_MID], [0, 9 + sg * 9.4, -2.6, 0.8, 5.0, W_BACK, W_MID, 0.5], [0, 9 + sg * 13.6, -7.4, 0.6, 2.2, W_BACK]], {"up": Vector3.BACK, "caps": "end"})
			taper(fin, [[0, 9, -7.4, 0.8, 2.6, W_TAIL], [0, 9 + sg * 2.4, -10.4, 0.7, 2.6, W_TAIL], [0, 9 + sg * 4.0, -13.0, 0.5, 1.0, W_TAIL]], {"caps": "end"})
		taper(fin, [[1.7, 8.4, 1.8, 0.7, 2.6, W_FIN], [3.4, 7.6, -0.8, 0.6, 2.8, W_FIN], [4.2, 7.0, -2.4, 0.5, 1.2, W_FIN]], {"twin": 1})
		detail(func() -> void:
			var ray := flat(p[2].darkened(0.16))
			for sg in [1.0, -1.0]:
				for i in 3: b(ray, 0, 9 + sg * (9.0 + i * 0.7) - 1.6, 0.2 - i * 2.0, 1.15, 3.2, 0.6, W_MID if i == 0 else W_BACK, {"turn": Vector3(-sg * 0.8, 0, 0)})
				taper(fin, [[0, 9 + sg * 13.2, -7.0, 0.5, 1.0, W_BACK], [0, 9 + sg * 14.8, -11.6, 0.35, 0.5, W_BACK, W_TAIL, 0.5]], {"caps": "end"})
				taper(flat(p[1]), [[sg * 0.5, 5.6, 4.4, 0.5, 0.9, W_HEAD], [sg * 0.9, 1.4, 1.2, 0.35, 0.5, W_MID]], {"up": Vector3.BACK, "caps": "end"}) # two threads under the chest
			b(flat(p[1].lightened(0.2)), 2.0, 11.0, 6.6, 0.6, 0.6, 2.2, W_HEAD, TW)
			b(flat(c.darkened(0.14)), 2.05, 6.8, 3.4, 0.5, 4.6, 0.7, W_HEAD, {"twin": 1, "turn": Vector3(-0.15, 0, 0)}) # gill
			for q in [[3.4, 11.4, W_MID], [3.6, 7.2, W_MID], [-1.0, 10.4, W_BACK], [-1.2, 7.4, W_BACK]]: b(flat(c.lightened(0.25)), 1.72, q[1], q[0], 0.6, 0.9, 1.3, q[2], TW)
			b(flat(c.darkened(0.3)), 0, 8.4, 10.6, 1.2, 0.5, 0.6, W_HEAD))
		return
	if id == "clownfish":
		_scale(22.0, 2)
		_water(7.0, 22.0, Vector3(3.4, 6.0, 3.0), Vector3(0, 8.6, 8.4))
		var white: Color = p[1]
		var line: Color = p[2]
		var st := flat(c, {"fine": 1.6, "bands": [[0.0, 0.09, white], [0.09, 0.115, line], [0.3, 0.325, line], [0.325, 0.445, white], [0.445, 0.47, line], [0.62, 0.645, line], [0.645, 0.775, white], [0.775, 0.8, line]]})
		var rows := [[0, 7.0, -8.0, 2.0, 4.4, W_TAIL, W_BACK, 0.4], [0, 7.0, -4.0, 4.4, 7.0, W_BACK], [0, 7.0, 0.6, 6.2, 9.4, W_MID, W_BACK, 0.2], [0, 7.0, 5.2, 7.0, 9.8, W_HEAD, W_MID, 0.4], [0, 7.0, 8.6, 6.4, 8.2, W_HEAD], [0, 6.6, 11.2, 4.4, 5.0, W_HEAD]]
		taper(st, rows, {"bev": 0.45})
		detail(func() -> void:
			plate(flat(c.lightened(0.1)), rows, "r", 3.6, 0.4, -0.36, 0.4, 0.35, 0.1)
			b(flat(c.darkened(0.12)), 2.9, 9.9, 8.6, 1.0, 0.7, 2.6, W_HEAD, {"twin": 1, "turn": Vector3(-0.1, -0.1, 0)})
		)
		b(flat(c.darkened(0.08), {"fine": 2.0, "marks": [["e", 0.8, 1.0, -0.8, 1.6, p[2]]]}), 0, 5.0, 11.4, 3.2, 2.6, 1.2, W_HEAD)
		b(flat(c, {"base": p[2], "base1": 0.2}), 0, 3.0, -9.6, 1.8, 8.0, 3.2, W_TAIL)
		b(flat(c, {"marks": [["rl", 0, -0.9, 0, 0, p[2]]]}), 0, 11.4, 1.0, 1.6, 2.8, 4.8, W_MID)
		b(flat(c, {"marks": [["rl", 0, -0.9, 0, 0, p[2]]]}), 0, 10.0, -4.0, 1.5, 2.4, 3.4, W_BACK)
		b(flat(c), 0, 0.8, -1.0, 1.4, 2.4, 3.6, W_MID)
		b(flat(c, {"base": p[2], "base1": 0.22}), 4.2, 4.0, 1.4, 1.2, 4.0, 4.0, W_FIN, {"twin": 1, "turn": Vector3(0, -0.45, 0)})
		eyes("s", 3.42, 8.6, 8.2, 2.4, 2.4, W_EYES)
		return
	var tuna := id == "tuna"
	var glow_ := id == "lantern_salmon"
	_scale(34.0, 2)
	_water(7.0, 34.0, Vector3(2.6, 5.0, 7.0), Vector3(0, 8.6, 11.6))
	var skin := coat(c, {"tone": 0.05, "under": p[2] if not tuna else p[1], "low": 0.34, "back": p[1] if not tuna and not glow_ else (p[2] if tuna else c.darkened(0.12)), "high": 0.74})
	if glow_: skin.marks = [["rl", 4, 4.6, 6, 5.8, p[1]], ["rl", 9, 4.2, 11, 5.4, p[1]], ["rl", 14, 4.6, 16, 5.8, p[1]]]
	var rows := [[0, 7, -13.4, 1.4, 2.6, W_TAIL], [0, 7, -8.2, 3.0, 4.6, W_BACK, W_TAIL, 0.3], [0, 7, -1.2, 5.4, 8.4, W_MID, W_BACK, 0.4], [0, 7, 3.4, 5.8, 9.2, W_MID], [0, 7, 7.4, 5.6, 8.6, W_HEAD, W_MID, 0.4], [0, 7, 12.0, 4.8, 6.6, W_HEAD], [0, 6.8, 16.4, 2.8, 3.4, W_HEAD]]
	taper(skin, rows, {"bev": 0.4})
	detail(func() -> void:
		var scale_ := coat(skin.back.lerp(c, 0.3), {"tone": 0.05})
		plate(scale_, rows, "t", 8.6, 1.4, -0.56, 0.56, 0.5, 0.3)
		plate(coat(skin.back), rows, "t", 2.0, -6.0, -0.56, 0.56, 0.5, 0.2, 2)
		plate(coat(c.lerp(p[2] if not tuna else p[1], 0.35)), rows, "r", 6.4, 0.6, -0.3, 0.44, 0.4, 0.1)
		plate(coat(c.lerp(p[2] if not tuna else p[1], 0.25)), rows, "r", 1.0, -5.8, -0.3, 0.4, 0.4, 0.05)
		plate(flat(c.darkened(0.12)), rows, "r", 10.2, 6.8, -0.62, 0.5, 0.15, 0.6) # gill cover, standing out behind
		if tuna: for i in 4: b(flat(Color("#ffd24a")), 0, 9.6 - i * 0.5, -6.4 - i * 1.7, 0.8, 1.2, 0.9, W_BACK if i < 2 else W_TAIL, {"turn": Vector3(-0.5, 0, 0)})
	)
	b(flat(DARK.lerp(Color("#a04848"), 0.7)), 0, 6.0, 14.6, 3.9, 0.7, 3.0, W_HEAD)
	eyes("s", 2.72, 8.6, 11.4, 2.4, 2.4, W_EYES, {"eye": Color(k.get("glare", "#ffe06a" if glow_ else WHITE.to_html(false)))})
	if k.has("glare"): # a mouth full of teeth, a little open, and a row of spikes
		taper(flat(p[2].darkened(0.1)), [[0, 3.9, 8.0, 4.6, 2.0, W_HEAD], [0, 4.0, 17.6, 3.6, 1.6, W_HEAD]])
		for i_ in 3:
			s.only = 1 if i_ == 2 else 0 # the last row only from near
			b(flat(WHITE), 1.6 - i_ * 0.1, 4.7, 12.6 + i_ * 2.0, 0.7, 1.5, 0.9, W_HEAD, TW)
			b(flat(p[1]), 0, 10.4 - i_ * 0.6, 5.0 - i_ * 5.4, 1.1, 3.6 - i_ * 0.6, 1.8, [W_HEAD, W_MID, W_BACK][i_], {"turn": Vector3(-0.6, 0, 0)})
		s.only = 0
	var fc: Color = p[1] if not tuna else p[2]
	var fin := flat(fc) if not glow_ else glow(c.darkened(0.08), 0.1, {"marks": [["rl", 0, -1.0, 0, 0, p[1]]], "tone": 0.0})
	b(fin, 0, 10.6, 1.4, 1.2, 3.6, 5.4, W_MID, {"turn": Vector3(0.12, 0, 0)})
	b(fin, 0, 9.4, -5.4, 1.0, 2.0, 2.6, W_BACK)
	b(fin, 0, 1.8, -3.6, 1.0, 2.8, 3.0, W_BACK)
	for sg in [1.0, -1.0]: b(fin, 0, 7.0 + sg * 2.4 - 1.4, -15.0, 1.2, 2.8, 4.4, W_TAIL, {"turn": Vector3(sg * 0.75, 0, 0)})
	for sg in [1.0, -1.0]: b(fin, 0, 7.0 + sg * 5.0 - 1.2, -17.0, 1.1, 2.4, 3.6, W_TAIL, {"turn": Vector3(sg * 0.95, 0, 0)})
	b(fin, 3.6, 1.6, 5.4, 1.0, 4.6, 3.0, W_FIN, {"twin": 1, "turn": Vector3(0.5, 0, 0.45)})

func _seal() -> void:
	info = {"leg": 0.5, "side": false, "fast": k.size[2], "size": k.size[1]}
	_scale(30.0, 2)
	_water(5.0, 30.0, Vector3(4.6, 3.2, 6.0), Vector3(0, 13.0, 13.6))
	var c := p[0] as Color
	# one long drop from the head to the tail
	var rows := [[0, 4.8, -13.0, 2.6, 2.2, W_TAIL], [0, 4.8, -10.0, 4.8, 4.2, W_TAIL, W_BACK, 0.5], [0, 4.9, -5.0, 8.4, 6.8, W_BACK], [0, 5.2, 0.0, 10.6, 8.6, W_MID, W_BACK, 0.4], [0, 5.6, 4.8, 10.8, 9.4, W_MID], [0, 5.6, 9.0, 8.6, 8.0, W_HEAD, W_MID, 0.5], [0, 5.0, 11.0, 5.6, 5.4, W_HEAD, W_MID, 0.5]]
	taper(coat(c, {"tone": 0.05, "under": p[1], "low": 0.24}), rows, {"bev": 0.3})
	taper(coat(c, {"tone": 0.05}), [[0, 5.6, 7.4, 9.0, 7.8, W_HEAD, W_MID, 0.3], [0, 9.0, 8.4, 7.8, 6.8, W_HEAD], [0, 13.0, 8.8, 6.8, 6.0, W_HEAD]], {"up": Vector3.BACK, "caps": "none"})
	taper(coat(c, {"tone": 0.04}), [[0, 12.8, 5.4, 5.8, 5.4, W_HEAD], [0, 13.0, 7.4, 7.8, 7.4, W_HEAD], [0, 12.6, 11.6, 7.8, 7.4, W_HEAD], [0, 12.6, 13.6, 6.6, 6.2, W_HEAD]])
	var snout := flat(p[1], {"fine": 2.0, "marks": [["e", 0.5, 0.6, -0.5, 1.0, p[2].darkened(0.3)]]})
	for sg in [1.0, -1.0]: taper(snout, [[sg * 1.3, 10.6, 13.0, 2.8, 2.8, W_HEAD], [sg * 1.3, 10.4, 15.2, 2.4, 2.2, W_HEAD]], {"caps": "end"}) # two round lips
	b(flat(DARK), 0, 11.4, 14.5, 1.9, 1.2, 1.4, W_HEAD)
	eyes("f", 2.2, 14.1, 13.75, 1.7, 2.0, W_EYES, {"white": 0.3})
	var fin := flat(p[2])
	taper(fin, [[4.4, 3.4, 5.4, 4.6, 1.8, W_FIN], [8.4, 1.6, 3.4, 4.2, 1.2, W_FIN], [10.6, 0.8, 0.8, 1.8, 0.7, W_FIN]], {"twin": 1, "wing": 1})
	taper(fin, [[0.8, 4.9, -12.4, 3.0, 1.5, W_TAIL], [3.0, 4.9, -16.0, 3.4, 1.0, W_TAIL], [4.4, 4.9, -18.6, 1.4, 0.6, W_TAIL]], {"twin": 1, "wing": 1})
	detail(func() -> void:
		plate(coat(p[2], {"tone": 0.03}), rows, "t", 5.6, 0.4, -0.56, 0.56, 0.5, 0.3)
		plate(coat(c.lerp(p[2], 0.5), {"tone": 0.03}), rows, "t", 1.0, -5.0, -0.56, 0.56, 0.5, 0.2)
		plate(coat(p[2], {"tone": 0.03}), rows, "t", -4.4, -10.0, -0.56, 0.56, 0.45, 0.2)
		b(flat(c.darkened(0.16)), 2.3, 15.4, 12.9, 2.0, 0.7, 1.8, W_HEAD, {"twin": 1, "turn": Vector3(0.1, 0, -0.12)}) # brows
		for i in 3: b(flat(WHITE), 3.6, 10.9 - i * 0.7, 14.4, 2.8, 0.25, 0.25, W_HEAD, {"twin": 1, "turn": Vector3(0, 0.25, 0.12 - i * 0.16)}) # whiskers
		for q in [[5.1, 7.0, 3.0, 1.4], [4.9, 5.8, -1.0, 1.1], [3.9, 6.2, -5.0, 1.0], [5.3, 5.0, 5.6, 1.0]]: b(flat(c.darkened(0.14)), q[0], q[1], q[2], 0.7, q[3], q[3], W_MID if q[2] > 0 else W_BACK, TW)
		for i in 2: b(flat(p[2].darkened(0.3)), 9.6 - i * 0.9, 0.7, 0.2 + i * 1.2, 0.5, 0.8, 1.0, W_FIN, TW)
	)

enum {J_BELL, J_RIM, J_ARMS, J_ARMS2, J_T, J_TT = J_T + 4}
func _jelly() -> void:
	plan = "jelly"
	s.first_twin = 99
	_scale(26.0)
	var g := 0.35 if not alien else 0.55
	bones([[Vector3(0, 22, 0), -1], [Vector3(0, 17, 0), J_BELL], [Vector3(0, 16, 0), J_BELL], [Vector3(0, 9, 0), J_ARMS]])
	# four bundles of threads around the edge, each with a second joint
	for i in 4: bones([[Vector3(cos(TAU * i / 4.0) * 6.6, 15.4, sin(TAU * i / 4.0) * 6.6), J_RIM]])
	for i in 4: bones([[Vector3(cos(TAU * i / 4.0) * 6.6, 8.6, sin(TAU * i / 4.0) * 6.6), J_T + i]])
	info = {"leg": 0.5, "size": k.size[1]}
	var up_ := {"up": Vector3.BACK, "bev": 0.55}
	var dome := glow(p[0], g * 0.55, {"tone": 0.08, "tip": p[2], "tip0": 0.9})
	var rows := [[0, 15.6, 0, 16.4, 16.4, J_RIM], [0, 18.6, 0, 17.4, 17.4, J_RIM, J_BELL, 0.6], [0, 22.6, 0, 14.4, 14.4, J_BELL], [0, 25.8, 0, 7.6, 7.6, J_BELL]]
	taper(dome, rows, up_)
	b(glow(p[2], g * 0.7), 0, 14.4, 0, 12.0, 1.6, 12.0, J_RIM)
	var heart := glow(p[1].lightened(0.25), g * 1.2)
	detail(func() -> void:
		for i in 4: # leaves over the bell, and a frill of flaps under its edge
			var a := TAU * i / 4.0
			var w := Vector3(cos(a), 0, sin(a))
			b(glow(p[2].lightened(0.1), g * 0.7), w.x * 6.0, 20.0, w.z * 6.0, 3.4, 5.2, 1.0, J_BELL, {"turn": Vector3(-0.62, PI / 2 - a, 0)})
			b(heart, cos(a + PI / 4) * 3.1, 25.2, sin(a + PI / 4) * 3.1, 2.4, 1.1, 2.4, J_BELL, {"turn": Vector3(0, -a, 0)})
		for i in 8:
			var a := TAU * i / 8.0
			b(glow(p[2] if i % 2 else p[0].lightened(0.12), g * 0.7), cos(a) * 8.1, 13.4 - (i % 2) * 0.7, sin(a) * 8.1, 3.6, 3.0 + (i % 2) * 0.7, 1.0, J_RIM, {"turn": Vector3(0.16, PI / 2 - a, 0)})
	)
	for i in 8:
		var q := i / 2
		var a := TAU * q / 4.0 + (0.42 if i % 2 else -0.42)
		var n: float = [6.0, 3.6, 5.0, 7.0, 4.0, 5.8, 3.4, 6.4][i]
		var st := glow([p[1], p[2], p[0]][i % 3], g * 0.9)
		var x := cos(a) * 6.4
		var z := sin(a) * 6.4
		taper(st, [[x, 15.2, z, 1.6, 1.6, J_T + q], [x, 8.4, z, 1.2, 1.2, J_T + q]], {"up": Vector3.BACK, "caps": "none"})
		taper(st, [[x, 8.8, z, 1.2, 1.2, J_TT + q], [x * 1.08, 8.8 - n * 0.6, z * 1.08, 1.0, 1.0, J_TT + q], [x, 8.8 - n, z, 1.9, 1.9, J_TT + q]], {"up": Vector3.BACK, "caps": "end"})
	# the arms in the middle, with ruffles
	taper(glow(p[1], g), [[0, 15.4, 0, 5.0, 5.0, J_ARMS], [0, 10.4, 0, 3.6, 3.6, J_ARMS], [0, 8.0, 0, 3.0, 3.0, J_ARMS]], {"up": Vector3.BACK, "caps": "none"})
	taper(heart, [[0, 8.8, 0, 3.0, 3.0, J_ARMS2], [0, 4.4, 0, 2.6, 2.6, J_ARMS2], [0, 0.6, 0, 1.0, 1.0, J_ARMS2]], {"up": Vector3.BACK, "caps": "end"})
	detail(func() -> void:
		for i in 6: b(heart if i % 2 else glow(p[2], g), [1.7, -1.7, 0.0][i % 3], 12.6 - i * 1.9, [0.6, 0.6, -1.7][i % 3], 2.0 - i * 0.12, 1.5, 2.0 - i * 0.12, J_ARMS if i < 3 else J_ARMS2, {"turn": Vector3(0, i * 0.9, 0.2)}))

enum {Q_BODY, Q_EYES, Q_FIN, Q_FINL, Q_A, Q_AL, Q_B, Q_BL, Q_C, Q_CL, Q_A2, Q_A2L, Q_B2, Q_B2L, Q_C2, Q_C2L}
func _squid() -> void:
	plan = "squid"
	s.first_twin = Q_FIN
	_scale(36.0, 2)
	var y := 6.0
	bones([[Vector3(0, y, 0), -1], [Vector3(0, y + 0.6, -2.0), Q_BODY]])
	pair(Vector3(2.4, y, 12.6), Q_BODY)
	var long: Array = [6.0, 8.0, 6.0]
	for i in 3: pair(Vector3(2.0, y + [2.2, 0.0, -2.2][i], -4.4), Q_BODY)
	for i in 3: pair(Vector3(2.4, y + [2.4, 0.0, -2.4][i], -4.4 - long[i]), Q_A + i * 2, 1)
	info = {"leg": 0.5, "size": k.size[1]}
	var c := p[0] as Color
	var rows := [[0, y, -0.6, 6.0, 6.0, Q_BODY], [0, y, 1.0, 8.0, 7.8, Q_BODY], [0, y, 6.0, 7.8, 7.4, Q_BODY], [0, y, 12.6, 5.4, 5.2, Q_BODY], [0, y, 18.6, 1.4, 1.4, Q_BODY]]
	taper(coat(c, {"tone": 0.08}), rows, {"bev": 0.3})
	taper(coat(c.lightened(0.08)), [[0, y, -4.8, 4.6, 4.6, Q_BODY], [0, y, -2.4, 6.4, 6.0, Q_BODY], [0, y, 0.4, 5.6, 5.4, Q_BODY]])
	eyes("s", 3.3, y + 0.5, -2.2, 3.0, 3.0, Q_EYES)
	taper(flat(p[2]), [[1.6, y, 12.4, 9.0, 1.5, Q_FIN], [5.6, y, 12.6, 6.6, 1.2, Q_FIN], [9.0, y, 11.0, 2.0, 0.8, Q_FIN]], {"twin": 1, "wing": 1})
	for i in 3:
		var bone := Q_A + i * 2
		var h: float = y + [2.0, 0.0, -2.0][i]
		var n: float = long[i]
		taper(flat(p[1]), [[1.7, h, -4.0, 2.2, 2.2, bone], [2.3, h, -4.6 - n, 1.6, 1.6, bone]], {"twin": 1, "caps": "none"})
		var e := -4.2 - n
		taper(flat(p[1].lightened(0.1)), [[2.3, h, e, 1.6, 1.6, bone + 6], [2.7, h + [0.8, 0.0, -0.8][i], e - 3.4, 1.2, 1.2, bone + 6], [2.8, h + [0.8, 0.0, -0.8][i], e - 5.6, 2.6 if i == 1 else 0.7, 1.6 if i == 1 else 0.7, bone + 6]], {"twin": 1})
	detail(func() -> void:
		plate(coat(p[2], {"tone": 0.04}), rows, "t", 1.4, 6.4, -0.6, 0.6, 0.6, 0.3)
		plate(coat(p[2].lerp(c, 0.4), {"tone": 0.04}), rows, "t", 6.0, 12.0, -0.6, 0.6, 0.55, 0.2)
		plate(coat(c.lightened(0.1), {"tone": 0.03}), rows, "r", 1.6, 9.0, -0.4, 0.4, 0.45, 0.2, 2)
		b(flat(p[2].darkened(0.1)), 3.0, y + 2.1, -2.2, 1.3, 0.8, 3.8, Q_BODY, {"twin": 1, "turn": Vector3(-0.1, 0, 0)}) # brows
		b(coat(c.darkened(0.1)), 0, y - 3.9, -1.4, 2.4, 1.6, 3.4, Q_BODY) # the funnel it shoots ahead with
		for q in [[3.6, 2.2, 4.0], [2.6, 3.0, 8.6], [3.6, -1.6, 6.4]]: b(flat(c.lightened(0.2)), q[0], y + q[1] - 0.5, q[2], 0.9, 1.0, 1.0, Q_BODY, TW)
		for i in 3: for j in 3: b(flat(WHITE.lerp(p[1], 0.3)), 0.95 + j * 0.15, y + [2.0, 0.0, -2.0][i] - 0.35, -5.4 - j * 1.7, 0.5, 0.7, 0.7, Q_A + i * 2, TW) # suckers
	)

enum {E_MID, E_NECK, E_HEAD, E_EYES, E_B1, E_B2, E_B3, E_JAW, E_FIN, E_FINL}
func _eel() -> void:
	plan = "eel"
	s.first_twin = E_FIN
	_scale(56.0, 2)
	var y := 5.4
	bones([[Vector3(0, y, 3), -1], [Vector3(0, y, 11), E_MID], [Vector3(0, y, 19), E_NECK], [Vector3(0, y + 1.6, 23.6), E_HEAD], [Vector3(0, y, -5), E_MID], [Vector3(0, y, -13), E_B1], [Vector3(0, y, -20), E_B2], [Vector3(0, y - 0.8, 21.6), E_HEAD]])
	pair(Vector3(4.2, y - 1.4, 15.0), E_NECK)
	info = {"leg": 0.5, "size": k.size[1]}
	var c := p[0] as Color
	var lava := glow(p[1], 0.6, {"tone": 0.05})
	var hot := glow(p[2], 0.7)
	var hide := coat(c, {"tone": 0.06})
	hide.shine = [0.0, 0.1, 0.0]
	# a glowing body under a back of dark plates
	var rows := [[0, y - 0.4, 20.4, 8.0, 9.0, E_NECK, E_HEAD, 0.5], [0, y - 0.2, 15.0, 8.8, 10.4, E_NECK], [0, y, 7.0, 8.4, 10.4, E_MID, E_NECK, 0.35], [0, y, -1.0, 7.8, 9.6, E_MID, E_B1, 0.35], [0, y, -9.0, 6.8, 8.2, E_B1, E_B2, 0.35], [0, y, -16.6, 5.2, 6.6, E_B2, E_B3, 0.35], [0, y, -23.4, 3.2, 4.6, E_B3], [0, y, -28.0, 1.4, 2.0, E_B3]]
	taper(lava, rows, {"bev": 0.25})
	for i in 7:
		var z := [19.4, 13.0, 6.0, -1.0, -8.0, -14.8, -21.2][i] as float
		var n := [3.4, 3.4, 3.6, 3.6, 3.4, 3.2, 3.6][i] as float
		var r := along(rows, z)
		var q := along(rows, z - n)
		var bone: int = [E_HEAD, E_NECK, E_MID, E_MID, E_B1, E_B2, E_B3][i]
		detail(func() -> void: taper(hide, [[0, r[0] + r[2] * 0.16, z + n * 0.75, r[1] * 1.02, r[2] * 0.74, bone], [0, r[0] + r[2] * 0.2, z, r[1] * 1.16, r[2] * 0.82, bone], [0, q[0] + q[2] * 0.16, z - n * 0.8, q[1] * 1.04, q[2] * 0.72, bone]]))
		afar(func() -> void: b(hide, 0, r[0] - r[2] * 0.22, z, r[1] * 1.1, r[2] * 0.82, n * 1.4, bone))
	# the head: a heavy skull, a jaw that opens on a glowing throat
	taper(hide, [[0, y + 1.4, 18.6, 8.6, 6.4, E_HEAD], [0, y + 1.8, 22.0, 10.4, 7.2, E_HEAD], [0, y + 1.4, 26.6, 8.6, 5.4, E_HEAD], [0, y + 0.6, 30.0, 5.4, 3.2, E_HEAD]])
	detail(func() -> void: taper(coat(c.darkened(0.12), {"tone": 0.05}), [[0, y - 3.0, 20.0, 8.2, 3.2, E_JAW], [0, y - 3.0, 25.4, 7.6, 2.8, E_JAW], [0, y - 2.6, 29.4, 4.8, 1.8, E_JAW]]))
	afar(func() -> void: taper(coat(c.darkened(0.12), {"tone": 0.05}), [[0, y - 3.0, 20.0, 8.2, 3.2, E_JAW], [0, y - 2.6, 29.4, 4.8, 1.8, E_JAW]]))
	b(hot, 0, y - 1.7, 24.4, 6.0, 1.0, 7.0, E_HEAD)
	eyes("s", 5.0, y + 2.2, 24.0, 2.6, 2.4, E_EYES, {"eye": Color("#ffd23c"), "white": 0.5, "shine": [0, 0, 0.8]})
	# fins
	taper(coat(c.darkened(0.1)), [[4.0, y - 1.6, 14.8, 4.2, 1.6, E_FIN], [7.6, y - 3.0, 12.6, 3.8, 1.1, E_FIN], [10.0, y - 3.8, 9.6, 1.4, 0.7, E_FIN]], {"twin": 1, "wing": 1})
	var spine := func(q: Array) -> void: taper(hot, [[0, y + 4.4, q[0], 1.4, q[2], q[3]], [0, y + 4.4 + q[1], q[0] - 2.6, 0.7, q[2] * 0.35, q[3]]], {"up": Vector3.BACK, "caps": "end"})
	spine.call([1.0, 3.8, 5.0, E_MID])
	detail(func() -> void: for q in [[9.0, 4.4, 5.6, E_MID], [-8.0, 3.4, 5.0, E_B1]]: spine.call(q))
	for sg in [1.0, -1.0]: taper(hot, [[0, y, -25.6, 1.4, 3.0, E_B3], [0, y + sg * 3.4, -29.6, 1.0, 1.6, E_B3], [0, y + sg * 5.0, -32.4, 0.6, 0.6, E_B3]], {"caps": "end"})
	detail(func() -> void:
		for i in 4: b(flat(WHITE.lerp(p[1], 0.15)), 3.4 - i * 0.42, y - 1.7, 25.6 + i * 1.2, 0.7, 1.4 - (i % 2) * 0.4, 0.7, E_JAW, TW) # teeth
		for i in 3: b(flat(WHITE.lerp(p[1], 0.15)), 3.5 - i * 0.5, y - 1.5, 26.2 + i * 1.3, 0.7, 1.3, 0.7, E_HEAD, TW)
		b(coat(c.darkened(0.2)), 4.3, y + 4.2, 23.6, 2.4, 1.0, 5.0, E_HEAD, {"twin": 1, "turn": Vector3(0.18, 0, 0.1)}) # brows
		b(hot, 0, y + 5.0, 22.6, 1.8, 0.7, 5.6, E_HEAD, {"turn": Vector3(0.05, 0, 0)})
		for q in [[19.4, 4.9, E_HEAD], [12.0, 5.0, E_NECK], [5.0, 4.8, E_MID], [-2.0, 4.5, E_MID], [-9.0, 3.9, E_B1]]: b(hot, q[1], y + 1.6, q[0], 0.6, 2.0, 1.1, q[2], {"twin": 1, "turn": Vector3(0.5, 0, 0)}) # gills, and glowing cuts along the side
		taper(coat(c.darkened(0.2)), [[1.8, y + 4.4, 20.4, 1.6, 1.6, E_HEAD], [3.0, y + 7.0, 16.6, 0.9, 0.9, E_HEAD]], {"twin": 1, "caps": "end"}) # horns that sweep back
	)

