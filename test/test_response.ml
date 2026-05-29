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
  Alcotest.(check string) "body" {|{"ok":true}|} (body response)

let test_redirect_response () =
  let response = run (Response.redirect "/next") in
  Alcotest.(check int) "status" 303 (status response);
  Alcotest.(check (option string))
    "location" (Some "/next")
    (Dream.header response "Location")

let () =
  Alcotest.run "response"
    [
      ( "helpers",
        [
          Alcotest.test_case "text" `Quick test_text_response;
          Alcotest.test_case "html" `Quick test_html_response;
          Alcotest.test_case "json" `Quick test_json_response;
          Alcotest.test_case "redirect" `Quick test_redirect_response;
        ] );
    ]
