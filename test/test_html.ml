open Loom

let contains ~needle text =
  let needle_length = String.length needle in
  let text_length = String.length text in
  let rec loop index =
    index + needle_length <= text_length
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let test_text_escaping () =
  Alcotest.(check string)
    "escaped text" "&amp;&lt;&gt;&quot;&#39;" (Html.text {|&<>"'|})

let test_raw_is_not_escaped () =
  Alcotest.(check string) "raw" "<span>ok</span>" (Html.raw "<span>ok</span>")

let test_attribute_escaping () =
  Alcotest.(check string)
    "link" {|<a href="/search?q=&quot;x&quot;&amp;page=1">Search</a>|}
    (Html.a ~href:{|/search?q="x"&page=1|} "Search")

let test_nested_nodes () =
  Alcotest.(check string)
    "nested list" "<ul><li>one</li><li><strong>two</strong></li></ul>"
    (Html.ul
       [
         Html.li [ Html.text "one" ];
         Html.li [ Html.raw "<strong>two</strong>" ];
       ])

let test_page_structure () =
  let page = Html.page ~title:"Home" [ Html.h1 "Hello" ] in
  Alcotest.(check bool) "doctype" true (contains ~needle:"<!doctype html>" page);
  Alcotest.(check bool)
    "charset" true
    (contains ~needle:{|<meta charset="utf-8">|} page);
  Alcotest.(check bool)
    "viewport" true
    (contains
       ~needle:
         {|<meta name="viewport" content="width=device-width, initial-scale=1">|}
       page);
  Alcotest.(check bool)
    "title" true
    (contains ~needle:"<title>Home</title>" page);
  Alcotest.(check bool)
    "stylesheet" true
    (contains ~needle:{|<link rel="stylesheet" href="/static/style.css">|} page);
  Alcotest.(check bool)
    "body" true
    (contains ~needle:"<body><h1>Hello</h1></body>" page)

let () =
  Alcotest.run "html"
    [
      ( "rendering",
        [
          Alcotest.test_case "text escaping" `Quick test_text_escaping;
          Alcotest.test_case "raw is not escaped" `Quick test_raw_is_not_escaped;
          Alcotest.test_case "attribute escaping" `Quick test_attribute_escaping;
          Alcotest.test_case "nested nodes" `Quick test_nested_nodes;
          Alcotest.test_case "page structure" `Quick test_page_structure;
        ] );
    ]
