// ActionCable is intentionally left disabled for this Hotwire-based POS flow.
// The legacy global `App` object and deprecated `action_cable.js` bundle confict
// with the modern Turbo/Stimulus stack and trigger the console errors.
//
// If WebSockets are needed later, initialize them in a proper Stimulus or Rails
// channel setup instead of loading the old global bundle here.

// require action_cable
// require_self
// require_tree ./channels

// (function() {
//   this.App || (this.App = {});
//   App.cable = ActionCable.createConsumer();
// }).call(this);
