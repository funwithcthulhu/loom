open Loom

let handler _ctx = Response.text "ok"

let test_get_route () =
  let route = Route.get "/articles" handler in
  Alcotest.(check string) "path" "/articles" (Route.path route);
  Alcotest.(check (option string))
    "method" (Some "GET")
    (Option.map Route.method_to_string (Route.method_ route))

let test_methods () =
  let cases =
    [
      ("GET", Route.get "/items" handler);
      ("POST", Route.post "/items" handler);
      ("PUT", Route.put "/items/:id" handler);
      ("DELETE", Route.delete "/items/:id" handler);
    ]
  in
  List.iter
    (fun (expected, route) ->
      Alcotest.(check (option string))
        expected (Some expected)
        (Option.map Route.method_to_string (Route.method_ route)))
    cases

let test_path_is_preserved () =
  let route = Route.put "/articles/:id/edit" handler in
  Alcotest.(check string) "path" "/articles/:id/edit" (Route.path route)

let test_static_route () =
  let route = Static.serve ~at:"/static" ~from:"public" in
  Alcotest.(check string) "path" "/static" (Route.path route);
  Alcotest.(check (option string))
    "method" None
    (Option.map Route.method_to_string (Route.method_ route));
  Alcotest.(check (option string))
    "directory" (Some "public") (Route.static_from route)

let () =
  Alcotest.run "route"
    [
      ( "construction",
        [
          Alcotest.test_case "get route" `Quick test_get_route;
          Alcotest.test_case "methods" `Quick test_methods;
          Alcotest.test_case "path is preserved" `Quick test_path_is_preserved;
          Alcotest.test_case "static route" `Quick test_static_route;
        ] );
    ]
