# Changelog

## Unreleased

- Frames of an asset that has changed since the page was loaded are kept verbatim.
  They were resolved to the current file, which showed unrelated lines as the
  source of the error.

## 0.1.0

First release.

- Captures uncaught JavaScript exceptions, unhandled promise rejections, Stimulus
  controller errors and Turbo failures in the browser and reports them through
  `ActiveSupport::ErrorReporter`, so Solid Errors records them alongside
  server-side errors.
- Resolves frames of your own assets back through the Propshaft digest and
  re-emits them as Ruby backtrace lines, so Solid Errors marks them as
  application code and renders the surrounding source.
- Normalises messages before reporting, so one recurring bug stays one row rather
  than splitting across the ids and URLs in its text.
- Bounded on every axis, since the ingest endpoint is unauthenticated by design:
  per-IP rate limit, body size, reports per request and per page, message length,
  frame count, and the generated exception-class registry.
