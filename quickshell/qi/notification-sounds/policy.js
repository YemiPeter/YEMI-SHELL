// From Quickintosh (GPL-3.0-or-later), notification-sounds/policy.js @ assembled-from-e73d11fadafc; see qi/NOTICE.
// One policy for banners, island notifications and manual sound previews.
function permitted(state) {
    return state.ready !== false && !state.replayed && !state.dnd && !state.suppress && state.volume > 0 &&
        (state.preview || (state.enabled && state.allowed && state.appSound));
}
if (typeof module !== 'undefined') module.exports = {permitted};
