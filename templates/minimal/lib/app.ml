open Loom

let home _ctx =
  Response.html
    (Html.page
       ~title:"Home"
       [ Html.h1 "Hello from Loom";
         Html.p "Edit lib/app.ml to get started.";
         Html.p "Static files are served from public/ under /static." ])

let routes =
  [ Route.get "/" home;
    Static.serve ~at:"/static" ~from:"public" ]

let app =
  App.make
    ~routes
    ~error_handler:Error.default_handler
    ()
