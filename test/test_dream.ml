open Loom

let response_body response = Lwt_main.run (Dream.body response)
let status response = Dream.status_to_int (Dream.status response)

let contains ~needle text =
  let needle_length = String.length needle in
  let text_length = String.length text in
  let rec loop index =
    index + needle_length <= text_length
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let request target = Dream.request ~method_:`GET ~target ""
let home _ctx = Response.text "home"
let boom _ctx = failwith "boom"

let make_app env =
  App.make ~config:(Config.make ~env ())
    ~routes:[ Route.get "/" home; Route.get "/boom" boom ]
    ~error_handler:Error.default_handler ()

let call app target = Dream.test (Loom_dream.handler app) (request target)

let test_home_route () =
  let response = call (make_app `Test) "/" in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string) "body" "home" (response_body response)

let test_not_found_page () =
  let response = call (make_app `Test) "/missing" in
  Alcotest.(check int) "status" 404 (status response);
  Alcotest.(check bool)
    "body" true
    (contains ~needle:"No route matched this request." (response_body response))

let test_development_error_detail () =
  let response = call (make_app `Development) "/boom" in
  Alcotest.(check int) "status" 500 (status response);
  Alcotest.(check bool)
    "body includes exception" true
    (contains ~needle:"Failure(&quot;boom&quot;)" (response_body response))

let test_production_error_hides_detail () =
  let response = call (make_app `Production) "/boom" in
  let body = response_body response in
  Alcotest.(check int) "status" 500 (status response);
  Alcotest.(check bool)
    "body hides exception" false
    (contains ~needle:"boom" body);
  Alcotest.(check bool)
    "body has generic message" true
    (contains ~needle:"could not complete" body)

let () =
  Alcotest.run "dream"
    [
      ( "handler",
        [
          Alcotest.test_case "home route" `Quick test_home_route;
          Alcotest.test_case "not found" `Quick test_not_found_page;
          Alcotest.test_case "development error detail" `Quick
            test_development_error_detail;
          Alcotest.test_case "production error hides detail" `Quick
            test_production_error_hides_detail;
        ] );
    ]
