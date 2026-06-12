type t = { request : Dream.request option; config : Config.t }

let make ?request ?(config = Config.make ()) () = { request; config }

let of_request ?(config = Config.make ()) request =
  { request = Some request; config }

let request t = t.request
let config t = t.config

let param t name =
  match t.request with
  | None -> None
  | Some request -> ( try Some (Dream.param request name) with _ -> None)

let query t name =
  match t.request with None -> None | Some request -> Dream.query request name

let queries t name =
  match t.request with None -> [] | Some request -> Dream.queries request name

let all_queries t =
  match t.request with None -> [] | Some request -> Dream.all_queries request

let form ?csrf t =
  match t.request with
  | None -> Lwt.return `Wrong_content_type
  | Some request -> Dream.form ?csrf request

let form_unchecked t = form ~csrf:false t

let cookie t name =
  match t.request with
  | None -> None
  | Some request -> Dream.cookie request name
