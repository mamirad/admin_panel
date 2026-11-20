import { Turbo } from "@hotwired/turbo-rails"
import "chartkick"
import "Chart.bundle"
//  1. Load jQuery FIRST and expose it globally —
//    everything below depends on window.$ existing
import "jquery.min"

// Just in case noConflict or something stripped it, be explicit:
window.$ = window.jQuery

// 2. Now load plugins that expect window.$ to already exist
import "bootstrap.bundle.min"
import "jquery.overlayScrollbars.min"
import "jquery.mousewheel"
import "raphael.min"
import "jquery.mapael.min"
import "usa_states.min"
import "Chart.min"
import "toastr"
import "select2"
import "adminlte"
import "dashboard2"
import "demo"
import "select2_toastr_init"
import "controllers"

Turbo.StreamActions.toast = function () {
  const message = this.getAttribute("message")
  const type = this.getAttribute("type") || "success"
  const toastrType = { notice: "info", alert: "error", danger: "error" }[type] || type

  if (message && window.toastr && typeof window.toastr[toastrType] === "function") {
    window.toastr[toastrType](message)
  }
}

Turbo.session.drive = false

function initializeSelect2() {
  $('.select2').each(function () {
    // if (!$(this).hasClass('select2-hidden-accessible')) {
    $(this).select2({
      width: '100%'
    });
    // }
  });
}

document.addEventListener('turbo:load', initializeSelect2);
document.addEventListener('turbo:frame-load', initializeSelect2);