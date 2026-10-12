pin "application", preload: true
pin "chartkick", to: "chartkick.js"
pin "Chart.bundle", to: "https://cdn.jsdelivr.net/npm/chart.js@4.4.7/dist/chart.umd.js"
pin "@hotwired/turbo-rails", to: "turbo.min.js", preload: true
pin "@hotwired/stimulus", to: "stimulus.min.js", preload: true
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js", preload: true
pin_all_from "app/javascript/controllers", under: "controllers"

# Legacy adminlte/jquery bundle temporarily added to confirm the conflict source.
# This is removed immediately after the diagnosis.
pin "jquery.min", to: "jquery.min.js"
pin "bootstrap.bundle.min", to: "bootstrap.bundle.min.js"
pin "jquery.overlayScrollbars.min", to: "jquery.overlayScrollbars.min.js"
pin "adminlte", to: "adminlte.js"
pin "demo", to: "demo.js"
pin "jquery.mousewheel", to: "jquery.mousewheel.js"
pin "raphael.min", to: "raphael.min.js"
pin "jquery.mapael.min", to: "jquery.mapael.min.js"
pin "usa_states.min", to: "usa_states.min.js"
pin "Chart.min", to: "Chart.min.js"
pin "dashboard2", to: "dashboard2.js"
pin "activestorage", to: "activestorage.js"
pin "toastr", to: "toastr.js"
pin "select2", to: "select2.js"
pin "select2_toastr_init", to: "select2_toastr_init.js"
