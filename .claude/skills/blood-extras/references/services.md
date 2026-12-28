# From a request to one durable write

## Exercise the contract offline

Copy [catalog](../examples/catalog/package.blood) with its [handler](../examples/catalog/lib.blood)
and [tests](../examples/catalog/lib_tests.blood) into an isolated package directory.
On Windows initialize the toolchain as in [SKILL.md](../SKILL.md), then run
`blood test`, `blood check` and `blood lint` there. This 0.0.23 library has no
host capabilities, external packages, listener or database.

`POST /items` accepts up to 256 bytes, for example `{"sku":7,"cents":125}`.
The handler uses `std.json.decode_bytes<Item>` with `@std.Json(deny_unknown_fields)`.
The default derive skips unknown fields. Required fields, duplicate keys for known
fields, numeric types and trailing data are checked during decoding. Check business
rules separately. Return stable errors without echoing request bytes.

| Input | Expected response and state |
|---|---|
| New SKU | 201 with the typed item and one new row |
| Same SKU and price, reordered fields | 200 with the original item and no extra row |
| Same SKU, different price | 409 and original price preserved |
| Wrong path or method, malformed JSON, oversized body, invalid price | 404, 405, 400, 413 or 422 respectively and no writes |
| Unavailable store | 503 with a generic error |

The handler only needs `Store`. The test layer also supplies `Inspect` so tests can
count rows without exposing test operations in the storage contract. One mutex
covers lookup and insert. Scope the provider across requests that share state.

## Add adapters when the project needs them

Review [dependency grants](packages.md) first. The API names below target 0.0.23.
Recheck them with `blood show --docs` inside the consuming package.

1. **[HTTP](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/http/README.md)** — implement an `http.App` layer needing `catalog.Store`.
   Register `b.add(.Post, "/items", 1, http.RoutePolicy { max_body: .Some(256) })?`
   in `routes`. Handle `http.unmatched_response(req)` before dispatching by route ID.
   Check authorization and JSON content type. Pass `req.body_bytes()` to the matched
   operation. Set the response content type to `application/json`. The example's
   body is already encoded, so wrapping it in `http.Response.json` would quote it.
   Include `Allow: POST` for a custom 405. Use audited TLS outside Blood in production.
2. **[SQL](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/README.md)** — implement `Store` with `needs { sql.Db }`.
   Enforce uniqueness in the database, scoped by authenticated tenant if applicable.
   Use bound parameters. In `sql.tx_write`, insert on conflict do nothing, then
   compare the stored price on conflict. Use `tx.exec` and `tx.query_one` on the
   same transaction. Propagate failures out of the block with `?` to roll back.
   Translate errors after the transaction. A timeout may follow a successful commit,
   so keep retries bounded and side effects safe to repeat.
3. **[SQLite tests](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/sqlite/README.md)** — use `std.sys.Clock.Fixed` and `sql.sqlite.Memory`.
   Exercise migrations, a forced failure between writes, rollback and two callers
   racing for one SKU. Verify row contents independently. For file persistence,
   close and reopen a disposable database before checking it.
4. **End to end** — use an ephemeral loopback listener with a readiness check,
   deadlines and guaranteed shutdown. Send the table cases through the real client.
   Verify actual status, headers, parsed body and resulting storage. Report live
   checks separately from offline passes. Keep credentials and real data out.

## Community examples to compare

- [Blust skill](https://github.com/amragaey/blust/blob/main/skills/blust/SKILL.md) separates handler logic and I/O under its framework rules.
- [bloodmem](https://github.com/VanTanev/bloodmem/blob/main/sqlite.blood) rechecks state under the write lock and arranges rollback on failure.
- [bloodreq](https://github.com/sn41lz/bloodreq/blob/main/src/live_tests.blood) exercises real loopback requests and coordinated shutdown.
