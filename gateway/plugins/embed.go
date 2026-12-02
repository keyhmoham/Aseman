// Package gatewayplugins embeds the first-party messenger plugins in the gateway binary.
package gatewayplugins

import "embed"

// FS holds one directory per plugin (manifest.json and main.js).
//
//go:embed all:generic all:whatsapp all:telegram all:discord all:signal all:slack all:meta all:gmessages all:gvoice all:twitter all:linkedin all:bluesky all:zulip all:irc
var FS embed.FS
