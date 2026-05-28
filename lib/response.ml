type t = Dream.response

let text ?(status = 200) body =
  Dream.respond ~code:status body

let html ?(status = 200) body =
  Dream.html ~code:status body

let json ?(status = 200) json =
  Dream.json ~code:status (Yojson.Safe.to_string json)

let redirect ?(status = 303) location =
  Dream.respond ~code:status ~headers:[ ("Location", location) ] ""

let not_found ?(body = "Not found") () =
  text ~status:404 body

let internal_server_error ?(body = "Internal server error") () =
  text ~status:500 body
