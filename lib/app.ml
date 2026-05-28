type error_handler = Context.t -> Error.t -> Response.t Dream.promise

type t =
  { config : Config.t;
    routes : Route.t list;
    error_handler : error_handler }

let make ?(config = Config.make ()) ~routes ~error_handler () =
  { config; routes; error_handler }

let config t = t.config
let routes t = t.routes
let error_handler t = t.error_handler
