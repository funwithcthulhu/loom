type t = string

let escape text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (function
      | '&' -> Buffer.add_string buffer "&amp;"
      | '<' -> Buffer.add_string buffer "&lt;"
      | '>' -> Buffer.add_string buffer "&gt;"
      | '"' -> Buffer.add_string buffer "&quot;"
      | '\'' -> Buffer.add_string buffer "&#39;"
      | c -> Buffer.add_char buffer c)
    text;
  Buffer.contents buffer

let attr name value = Printf.sprintf {| %s="%s"|} name (escape value)

let render_attrs attributes =
  attributes
  |> List.map (fun (name, value) -> attr name value)
  |> String.concat ""

let node ?(attrs = []) name children =
  Printf.sprintf "<%s%s>%s</%s>" name (render_attrs attrs)
    (String.concat "" children)
    name

let text value = escape value
let raw value = value
let h1 value = node "h1" [ text value ]
let p value = node "p" [ text value ]
let a ~href label = node ~attrs:[ ("href", href) ] "a" [ text label ]
let li children = node "li" children
let ul items = node "ul" items

let div ?class_ children =
  let attrs =
    match class_ with None -> [] | Some value -> [ ("class", value) ]
  in
  node ~attrs "div" children

let page ~title body =
  let title = node "title" [ text title ] in
  let head =
    node "head"
      [
        {|<meta charset="utf-8">|};
        {|<meta name="viewport" content="width=device-width, initial-scale=1">|};
        title;
        {|<link rel="stylesheet" href="/static/style.css">|};
      ]
  in
  let body = node "body" body in
  "<!doctype html>" ^ node "html" [ head; body ]
