open Loom

let handler _ctx = Response.text "ok"

let test_get_route () =
  let route = Route.get "/articles" handler in
  Alcotest.(check string) "path" "/articles" (Route.path route);
  Alcotest.(check (option string))
    "method" (Some "GET")
    (Option.map Route.method_to_string (Route.method_ route))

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
          Alcotest.test_case "static route" `Quick test_static_route;
        ] );
    ]
