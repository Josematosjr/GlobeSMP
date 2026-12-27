// Package launcher lends the launcher's look, its worlds and its icon to the website that backend/ serves, so there
// is one copy of each. The launcher itself doesn't use this file, and package.json keeps it out of the installers.
package launcher

import "embed"

//go:embed icon.png ui/style.css ui/fonts ui/space ui/ships ui/worlds
var Files embed.FS
