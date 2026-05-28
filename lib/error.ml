let page ~title message =
  Html.page ~title
    [ Html.h1 title;
      Html.p message ]

let not_found _ctx =
  Response.html ~status:404 (page ~title:"Not found" "No route matched this request.")

let default_handler ctx exn =
  let env = Config.env (Context.config ctx) in
  let message =
    match env with
    | `Development | `Test -> Printexc.to_string exn
    | `Production -> "The server could not complete the request."
  in
  Response.html ~status:500 (page ~title:"Internal server error" message)
