# {{project_name}}

{{project_name}} is a small Loom application.

## Run

```sh
opam install . --deps-only
dune exec {{package_name}}
```

Open <http://127.0.0.1:8080/>.

The home page is defined in `lib/app.ml`. Static files are served from
`public/` under `/static`.
