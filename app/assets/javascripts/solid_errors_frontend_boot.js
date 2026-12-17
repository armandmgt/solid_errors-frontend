// Reports a page whose JavaScript never started.
//
// A missing pin, a module that 404s or a syntax error anywhere in the import graph
// stops every module on the page, the reporter included. This is a classic script
// for that reason: it runs whatever happens to the modules.

(() => {
  let cause = null

  function onError({ message, filename, lineno, colno }) {
    cause ||= { message, stack: filename ? `    at ${filename}:${lineno || 0}:${colno || 0}` : undefined }
  }

  // The load event waits for modules, so by then start() has run or never will.
  function onLoad() {
    window.removeEventListener("error", onError)

    // Browsers without import maps can't run the modules at all.
    if (window.solidErrorsFrontendStarted || !HTMLScriptElement.supports?.("importmap")) return

    const meta = document.querySelector("meta[name='solid-errors-frontend']")
    if (!meta) return

    const report = {
      name: "NotStarted",
      message: ["JavaScript did not start", cause?.message].filter(Boolean).join(": "),
      stack: cause?.stack,
      source: "boot",
      context: {
        url: window.location.href,
        referrer: document.referrer || undefined,
        viewport: `${window.innerWidth}x${window.innerHeight}`
      }
    }

    fetch(JSON.parse(meta.content).endpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ reports: [report] }),
      keepalive: true,
      credentials: "same-origin"
    }).catch(() => {})
  }

  window.addEventListener("error", onError)
  window.addEventListener("load", onLoad)
})()
