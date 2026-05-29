open Loom

let run promise = Lwt_main.run promise
let body response = run (Dream.body response)
let status response = Dream.status_to_int (Dream.status response)

let test_text_response () =
  let response = run (Response.text ~status:201 "created") in
  Alcotest.(check int) "status" 201 (status response);
  Alcotest.(check string) "body" "created" (body response)

let test_html_response () =
  let response = run (Response.html (Html.h1 "Hello")) in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string)
    "content-type" "text/html; charset=utf-8"
    (Option.value ~default:"" (Dream.header response "Content-Type"))

let test_json_response () =
  let response = run (Response.json (`Assoc [ ("ok", `Bool true) ])) in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string)
    "content-type" "application/json"
    (Option.value ~default:"" (Dream.header response "Content-Type"));
  Alcotest.(check string) "body" {|{"ok":true}|} (body response)

let test_redirect_response () =
  let response = run (Response.redirect "/next") in
  Alcotest.(check int) "status" 303 (status response);
  Alcotest.(check (option string))
    "location" (Some "/next")
    (Dream.header response "Location")

let test_error_responses () =
  let not_found = run (Response.not_found ()) in
  let server_error = run (Response.internal_server_error ()) in
  Alcotest.(check int) "not found status" 404 (status not_found);
  Alcotest.(check string) "not found body" "Not found" (body not_found);
  Alcotest.(check int) "server error status" 500 (status server_error);
  Alcotest.(check string)
    "server error body" "Internal server error" (body server_error)

let () =
  Alcotest.run "response"
    [
      ( "helpers",
        [
          Alcotest.test_case "text" `Quick test_text_response;
          Alcotest.test_case "html" `Quick test_html_response;
          Alcotest.test_case "json" `Quick test_json_response;
          Alcotest.test_case "redirect" `Quick test_redirect_response;
          Alcotest.test_case "error responses" `Quick test_error_responses;
        ] );
    ]
