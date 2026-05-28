type t =
  | Not_found
  | Exception of exn

let page ~title message =
  Html.page ~title
    [ Html.h1 title;
      Html.p message ]

let not_found () =
  Response.html ~status:404 (page ~title:"Not found" "No route matched this request.")

let internal_server_error ctx exn =
  let env = Config.env (Context.config ctx) in
  let message =
    match env with
    | `Development | `Test -> Printexc.to_string exn
    | `Production -> "The server could not complete the request."
  in
  Response.html ~status:500 (page ~title:"Internal server error" message)

let default_handler ctx = function
  | Not_found -> not_found ()
  | Exception exn -> internal_server_error ctx exn
