let route_path at =
  let at =
    if String.length at > 1 && at.[String.length at - 1] = '/' then
      String.sub at 0 (String.length at - 1)
    else
      at
  in
  at ^ "/**"

let wrap app handler request =
  let config = Loom.App.config app in
  let ctx = Loom.Context.make ~request ~config () in
  Lwt.catch
    (fun () -> handler ctx)
    (fun exn -> Loom.App.error_handler app ctx (Loom.Error.Exception exn))

let not_found app request =
  let config = Loom.App.config app in
  let ctx = Loom.Context.make ~request ~config () in
  Loom.App.error_handler app ctx Loom.Error.Not_found

let dream_route app = function
  | Loom.Route.Endpoint endpoint ->
      let handler = wrap app endpoint.handler in
      begin
        match endpoint.method_ with
        | Get -> Dream.get endpoint.path handler
        | Post -> Dream.post endpoint.path handler
        | Put -> Dream.put endpoint.path handler
        | Delete -> Dream.delete endpoint.path handler
      end
  | Static static ->
      Dream.get (route_path static.at) (Dream.static static.from)

let handler app =
  let routes =
    app
    |> Loom.App.routes
    |> List.map (dream_route app)
  in
  Dream.router
    (routes
     @ [ Dream.any "/" (not_found app);
         Dream.any "/**" (not_found app) ])

let run ?interface ?port app =
  Dream.run ?interface ?port (handler app)
