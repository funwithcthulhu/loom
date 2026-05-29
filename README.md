# Loom

Loom is an early full-stack web framework for OCaml. The current version gives
you a small Dream-based runtime and a generator for server-rendered
applications.

Status: early experimental. The public API is still expected to change.

## Install From Source

```sh
git clone https://github.com/funwithcthulhu/loom.git
cd loom
opam install . --deps-only --with-test
dune build
```

## Create An App

```sh
dune exec loom -- new blog
cd blog
opam install . --deps-only
dune exec blog
```

The generated app starts a local server and serves a page at `/`. Static files
are served from `public/` under `/static`.

## Development

```sh
dune build @all
dune runtest
dune fmt
```

## Route Example

```ocaml
open Loom

let home _ctx =
  Response.html
    (Html.page
       ~title:"Home"
       [ Html.h1 "Hello from Loom";
         Html.p "Edit lib/app.ml to get started." ])

let routes =
  [ Route.get "/" home;
    Static.serve ~at:"/static" ~from:"public" ]

let app =
  App.make
    ~routes
    ~error_handler:Error.default_handler
    ()
```

Run it with the Dream adapter:

```ocaml
let () =
  Loom_dream.run App.app
```

## v0.1 Scope

Included:

- A core library named `loom`
- A Dream adapter named `loom.dream`
- A CLI executable named `loom`
- Response helpers for text, HTML, JSON, redirects, 404, and 500 responses
- Small HTML helpers for server-rendered pages
- Route helpers for common HTTP methods
- Default 404 and 500 HTML responses
- Static file serving through Dream
- A minimal project generator
- Tests for routes, responses, and generated projects

Not implemented yet:

- Database access or migrations
- Authentication, sessions, CSRF helpers, or flash messages
- Background jobs or mailers
- A custom template language
- JavaScript bundling or frontend framework integration
- Production deployment conventions

## Template Paths

`loom new` looks for templates in this order:

1. `LOOM_TEMPLATE_DIR`
2. `./templates`
3. `$OPAM_SWITCH_PREFIX/share/loom/templates`

Use `loom paths` to print the candidate directories.

## Short Roadmap

Likely next areas are forms and validation, sessions and CSRF, Caqti database
integration, migrations, authentication scaffolding, a test client, background
jobs, a mailer, optional typed RPC or Melange integration, an asset manifest,
and production deployment notes.
