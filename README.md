# Loom

Loom is a small application-structure layer for Dream. It provides routing
conventions, a handler context, page rendering helpers, static assets, and a
tested project layout for small OCaml web applications.

Status: early experimental. The public API may change before a tagged release.

Loom does not try to replace Dream. Handlers receive a Loom context that keeps
the original `Dream.request` available, and responses are still Dream
responses.

## Install From Source

```sh
git clone https://github.com/funwithcthulhu/loom.git
cd loom
opam install . --deps-only --with-test
dune build @all
```

## Minimal App

```ocaml
open Loom

let home _ctx =
  Page.html ~title:"Home"
    [ Html.h1 "Hello from Loom";
      Html.p "Edit the routes and handlers to fit the application." ]

let routes =
  Router.[
    get "/" home;
    Static.serve ~at:"/static" ~from:"public";
  ]

let app = App.make ~routes ~error_handler:Error.default_handler ()
let () = Loom_dream.run app
```

## Routing And Context

Loom routes use Dream path syntax. Path and query parameters are read from the
handler context.

```ocaml
let show_post ctx =
  let slug = Context.param ctx "slug" |> Option.value ~default:"missing" in
  Page.html ~title:"Post" [ Html.h1 slug ]

let search ctx =
  let q = Context.query ctx "q" |> Option.value ~default:"" in
  Response.text q

let routes =
  Router.[
    get "/posts/:slug" show_post;
    get "/search" search;
  ]
```

For form posts, `Context.form` delegates to `Dream.form` and keeps Dream's
default CSRF behavior. Use `Context.form_unchecked` only for routes that
intentionally parse a form without CSRF checking. Loom v0.1.0 does not provide
a CSRF/session layer.

## Static Assets

```ocaml
let routes =
  Router.[
    get "/" home;
    Static.serve ~at:"/static" ~from:"public";
  ]
```

Static file serving is handled by Dream.

## Generated Apps

```sh
dune exec loom -- new blog
cd blog
opam install . --deps-only
dune exec blog
```

`loom new` looks for templates in this order:

1. `LOOM_TEMPLATE_DIR`
2. `./templates`
3. `$OPAM_SWITCH_PREFIX/share/loom/templates`

Use `loom paths` to print the candidate directories.

## Example

The checked-in example app shows routes, path parameters, query parameters, a
small form, page rendering, static assets, and a custom 404 handler.

```sh
dune exec examples/basic/main.exe
```

## Development

```sh
dune build @all
dune runtest
dune fmt
```

## v0.1.0 Scope

Included:

- `loom` library with `App`, `Context`, `Router`, `Page`, `Html`, `Static`,
  and `Response`
- `loom.dream` adapter
- `loom` CLI with `version`, `paths`, `doctor`, and `new`
- Minimal generated app template
- Basic example app
- Integration tests over routing, context helpers, rendering, and generation

Not included:

- database layer
- authentication or sessions
- CSRF helpers
- client-side framework integration
- deployment automation
