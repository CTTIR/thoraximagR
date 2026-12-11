/* Match Plotly's drawing buffer to the article column, including mobile
   legend placement. A fixed knitr width must not widen the whole page. */
(function () {
  "use strict";
  var queued = false;
  function resizePlots() {
    queued = false;
    if (!window.Plotly) return;
    document.querySelectorAll("#main .plotly.html-widget, .contents .plotly.html-widget").forEach(function (el) {
      if (!el._fullLayout || !el.parentElement) return;
      var width = Math.floor(el.parentElement.getBoundingClientRect().width);
      if (width < 1) return;
      var small = width < 600;
      var orientation = small ? "h" : "v";
      if (Math.abs(el._fullLayout.width - width) < 2 &&
          el._fullLayout.legend && el._fullLayout.legend.orientation === orientation) return;
      window.Plotly.relayout(el, {
        width: width,
        "legend.orientation": orientation,
        "legend.x": small ? 0 : 1.02,
        "legend.y": small ? -0.05 : 1,
        "legend.font.size": small ? 10 : 12,
        "margin.b": small ? 95 : 0
      });
    });
  }
  function schedule() {
    if (!queued) { queued = true; window.requestAnimationFrame(resizePlots); }
  }
  function start() {
    var contents = document.querySelector("#main, .contents");
    if (!contents) return;
    if (window.ResizeObserver) new ResizeObserver(schedule).observe(contents);
    new MutationObserver(schedule).observe(contents, {childList: true, subtree: true});
    window.addEventListener("resize", schedule);
    schedule();
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
})();
