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

let request ?(method_ = `GET) ?(headers = []) ?(body = "") target =
  Dream.request ~method_ ~target ~headers body

let home _ctx = Response.text "home"
let create _ctx = Response.text ~status:201 "created"
let redirect _ctx = Response.redirect "/target"

let show_post ctx =
  match Context.param ctx "slug" with
  | Some slug -> Response.text slug
  | None -> Response.text ~status:500 "missing slug"

let search ctx =
  let query = Context.query ctx "q" |> Option.value ~default:"" in
  Response.text query

let submit ctx =
  Lwt.bind (Context.form_unchecked ctx) (function
    | `Ok fields ->
        let message =
          List.assoc_opt "message" fields |> Option.value ~default:""
        in
        Response.text message
    | _ -> Response.text ~status:400 "bad form")

let submit_checked ctx =
  Lwt.bind (Context.form ctx) (function
    | `Ok _ -> Response.text "accepted"
    | _ -> Response.text ~status:400 "bad form")

let page _ctx = Page.html ~title:"Page" [ Html.h1 "Rendered page" ]
let boom _ctx = failwith "boom"

let make_app env =
  App.make ~config:(Config.make ~env ())
    ~routes:
      [
        Route.get "/" home;
        Route.post "/items" create;
        Route.get "/redirect" redirect;
        Route.get "/posts/:slug" show_post;
        Route.get "/search" search;
        Route.post "/submit" submit;
        Route.post "/submit-checked" submit_checked;
        Route.get "/page" page;
        Route.get "/boom" boom;
      ]
    ~error_handler:Error.default_handler ()

let call ?method_ app target =
  Dream.test (Loom_dream.handler app) (request ?method_ target)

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

let test_method_mapping () =
  let app = make_app `Test in
  let post_response = call ~method_:`POST app "/items" in
  let get_response = call ~method_:`GET app "/items" in
  Alcotest.(check int) "post status" 201 (status post_response);
  Alcotest.(check string) "post body" "created" (response_body post_response);
  Alcotest.(check int) "get status" 404 (status get_response)

let test_redirect_response_is_preserved () =
  let response = call (make_app `Test) "/redirect" in
  Alcotest.(check int) "status" 303 (status response);
  Alcotest.(check (option string))
    "location" (Some "/target")
    (Dream.header response "Location")

let test_path_params () =
  let response = call (make_app `Test) "/posts/hello-world" in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string) "body" "hello-world" (response_body response)

let test_query_params () =
  let response = call (make_app `Test) "/search?q=loom" in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string) "body" "loom" (response_body response)

let test_form_params () =
  let request =
    request ~method_:`POST
      ~headers:[ ("Content-Type", "application/x-www-form-urlencoded") ]
      ~body:"message=hello+loom" "/submit"
  in
  let response = Dream.test (Loom_dream.handler (make_app `Test)) request in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check string) "body" "hello loom" (response_body response)

let test_checked_form_rejects_plain_post () =
  let request =
    request ~method_:`POST
      ~headers:[ ("Content-Type", "application/x-www-form-urlencoded") ]
      ~body:"message=hello+loom" "/submit-checked"
  in
  let response = Dream.test (Loom_dream.handler (make_app `Test)) request in
  Alcotest.(check int) "status" 400 (status response);
  Alcotest.(check string) "body" "bad form" (response_body response)

let test_page_rendering () =
  let response = call (make_app `Test) "/page" in
  let body = response_body response in
  Alcotest.(check int) "status" 200 (status response);
  Alcotest.(check bool)
    "title" true
    (contains ~needle:"<title>Page</title>" body);
  Alcotest.(check bool)
    "body" true
    (contains ~needle:"<h1>Rendered page</h1>" body)

let test_static_mount_path_mapping () =
  Alcotest.(check string)
    "plain mount" "/static/**"
    (Loom_dream.route_path "/static");
  Alcotest.(check string)
    "trailing slash" "/static/**"
    (Loom_dream.route_path "/static/")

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
          Alcotest.test_case "method mapping" `Quick test_method_mapping;
          Alcotest.test_case "redirect response is preserved" `Quick
            test_redirect_response_is_preserved;
          Alcotest.test_case "path params" `Quick test_path_params;
          Alcotest.test_case "query params" `Quick test_query_params;
          Alcotest.test_case "form params" `Quick test_form_params;
          Alcotest.test_case "checked form rejects plain post" `Quick
            test_checked_form_rejects_plain_post;
          Alcotest.test_case "page rendering" `Quick test_page_rendering;
          Alcotest.test_case "static mount path mapping" `Quick
            test_static_mount_path_mapping;
          Alcotest.test_case "development error detail" `Quick
            test_development_error_detail;
          Alcotest.test_case "production error hides detail" `Quick
            test_production_error_hides_detail;
        ] );
    ]
