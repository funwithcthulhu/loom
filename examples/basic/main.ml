open Loom

let page ~title body = Page.html ~title body

let home _ctx =
  page ~title:"Loom basic example"
    [
      Html.h1 "Loom basic example";
      Html.p "This page is rendered through Loom.Page.";
      Html.ul
        [
          Html.li [ Html.a ~href:"/hello/ocaml" "Path parameter" ];
          Html.li [ Html.a ~href:"/search?q=loom" "Query parameter" ];
          Html.li [ Html.a ~href:"/contact" "Form example" ];
        ];
    ]

let hello ctx =
  let name = Context.param ctx "name" |> Option.value ~default:"unknown" in
  page ~title:"Hello" [ Html.h1 ("Hello, " ^ name) ]

let search ctx =
  let query = Context.query ctx "q" |> Option.value ~default:"" in
  page ~title:"Search" [ Html.h1 "Search"; Html.p ("q = " ^ query) ]

let contact_form _ctx =
  page ~title:"Contact"
    [
      Html.h1 "Contact";
      Html.raw
        {|<form method="POST" action="/contact"><input name="message"><button>Send</button></form>|};
    ]

let contact ctx =
  Lwt.bind (Context.form_unchecked ctx) (function
    | `Ok fields ->
        let message =
          List.assoc_opt "message" fields |> Option.value ~default:""
        in
        page ~title:"Received" [ Html.h1 "Received"; Html.p message ]
    | _ -> Response.text ~status:400 "invalid form")

let not_found _ctx _error =
  page ~title:"Not found"
    [ Html.h1 "Not found"; Html.p "No example route matched." ]

let routes =
  Router.
    [
      get "/" home;
      get "/hello/:name" hello;
      get "/search" search;
      get "/contact" contact_form;
      post "/contact" contact;
      Static.serve ~at:"/static" ~from:"examples/basic/public";
    ]

let app = App.make ~routes ~error_handler:not_found ()
let () = Loom_dream.run app
