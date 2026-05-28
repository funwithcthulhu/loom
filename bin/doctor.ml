type tool =
  { name : string;
    required : bool;
    available : bool }

let command_exists name =
  let command =
    if Sys.win32 then
      Printf.sprintf "where %s >NUL 2>NUL" name
    else
      Printf.sprintf "command -v %s >/dev/null 2>&1" name
  in
  Sys.command command = 0

let check_tool required name =
  { name; required; available = command_exists name }

let tools () =
  List.map (check_tool true) [ "ocaml"; "opam"; "dune" ]
  @ List.map (check_tool false) [ "psql"; "sqlite3"; "node"; "npm" ]

let print_tool tool =
  let status =
    if tool.available then
      "ok"
    else if tool.required then
      "missing"
    else
      "missing optional"
  in
  Printf.printf "%-8s %s\n" tool.name status

let run () =
  let tools = tools () in
  List.iter print_tool tools;
  let missing_required =
    tools
    |> List.filter (fun tool -> tool.required && not tool.available)
    |> List.map (fun tool -> tool.name)
  in
  match missing_required with
  | [] -> Ok ()
  | tools -> Error (Printf.sprintf "missing required tools: %s" (String.concat ", " tools))
