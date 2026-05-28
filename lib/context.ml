type t =
  { request : Dream.request option;
    config : Config.t }

let make ?request ?(config = Config.make ()) () =
  { request; config }

let request t = t.request
let config t = t.config
