type method_ =
  | Get
  | Post
  | Put
  | Delete

type handler = Context.t -> Response.t Dream.promise

type endpoint =
  { method_ : method_;
    path : string;
    handler : handler }

type static =
  { at : string;
    from : string }

type t =
  | Endpoint of endpoint
  | Static of static

let endpoint method_ path handler =
  Endpoint { method_; path; handler }

let get path handler = endpoint Get path handler
let post path handler = endpoint Post path handler
let put path handler = endpoint Put path handler
let delete path handler = endpoint Delete path handler

let static ~at ~from =
  Static { at; from }

let method_ = function
  | Endpoint endpoint -> Some endpoint.method_
  | Static _ -> None

let path = function
  | Endpoint endpoint -> endpoint.path
  | Static static -> static.at

let static_from = function
  | Endpoint _ -> None
  | Static static -> Some static.from

let method_to_string = function
  | Get -> "GET"
  | Post -> "POST"
  | Put -> "PUT"
  | Delete -> "DELETE"
