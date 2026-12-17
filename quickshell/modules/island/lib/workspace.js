// The island's workspace tick: on a workspace switch the clock rolls away and
// the workspace's name rolls in for about a second. The island keeps its size.
var rollMs = 160;   // one roll (out or in)
var holdMs = 900;   // how long the workspace stays before the clock comes back

// "special:magic" -> "magic"; a name that is only the id -> the id.
function workspaceLabel(ws) {
    if (!ws) return "";
    var name = ws.name ? String(ws.name) : "";
    if (name.indexOf("special:") === 0) name = name.slice(8);
    return name !== "" ? name : String(ws.id);
}
