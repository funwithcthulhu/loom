type names = {
  project_name : string;
  package_name : string;
  module_name : string;
}

let is_ident_char = function
  | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' -> true
  | '-' | '_' -> true
  | _ -> false

let package_name name =
  let buffer = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      let c = if is_ident_char c then Char.lowercase_ascii c else '_' in
      let c = match c with '-' -> '_' | c -> c in
      Buffer.add_char buffer c)
    name;
  let value = Buffer.contents buffer in
  match value with
  | "" -> "app"
  | value when value.[0] >= 'a' && value.[0] <= 'z' -> value
  | value -> "app_" ^ value

let module_name package_name = String.capitalize_ascii package_name

let names project_name =
  let package_name = package_name project_name in
  { project_name; package_name; module_name = module_name package_name }

let has_path_separator name =
  String.exists (function '/' | '\\' -> true | _ -> false) name

let validate_project_name project_name =
  if String.trim project_name = "" then Error "project name must not be empty"
  else if has_path_separator project_name then
    Error "project name must not contain path separators"
  else Ok ()

let replace_all ~pattern ~with_ text =
  let pattern_length = String.length pattern in
  let text_length = String.length text in
  let buffer = Buffer.create text_length in
  let rec loop index =
    if index >= text_length then ()
    else if
      index + pattern_length <= text_length
      && String.sub text index pattern_length = pattern
    then begin
      Buffer.add_string buffer with_;
      loop (index + pattern_length)
    end
    else begin
      Buffer.add_char buffer text.[index];
      loop (index + 1)
    end
  in
  loop 0;
  Buffer.contents buffer

let replace_names names text =
  text
  |> replace_all ~pattern:"{{project_name}}" ~with_:names.project_name
  |> replace_all ~pattern:"{{package_name}}" ~with_:names.package_name
  |> replace_all ~pattern:"{{module_name}}" ~with_:names.module_name

let text_file path =
  match Filename.basename path with
  | "dune" | "dune-project" | "README.md" -> true
  | basename ->
      List.exists
        (fun suffix -> Filename.check_suffix basename suffix)
        [ ".ml"; ".mli"; ".opam"; ".css"; ".md" ]

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () ->
      let length = in_channel_length channel in
      really_input_string channel length)

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out channel)
    (fun () -> output_string channel contents)

let ensure_dir path =
  let rec loop path =
    if path = Filename.dirname path || Sys.file_exists path then ()
    else begin
      loop (Filename.dirname path);
      Unix.mkdir path 0o755
    end
  in
  loop path

let copy_file names ~src ~dst =
  ensure_dir (Filename.dirname dst);
  let contents = read_file src in
  let contents =
    if text_file src then replace_names names contents else contents
  in
  write_file dst contents

let rec copy_tree names ~src ~dst =
  if Sys.is_directory src then begin
    ensure_dir dst;
    Sys.readdir src |> Array.to_list
    |> List.iter (fun entry ->
        let src_entry = Filename.concat src entry in
        let dst_entry =
          let entry =
            if entry = "template.opam" then names.package_name ^ ".opam"
            else replace_names names entry
          in
          Filename.concat dst entry
        in
        copy_tree names ~src:src_entry ~dst:dst_entry)
  end
  else copy_file names ~src ~dst

let create ?template_root ~dir ~force project_name =
  match validate_project_name project_name with
  | Error message -> Error message
  | Ok () -> (
      let names = names project_name in
      let template_root =
        match template_root with
        | Some path -> Ok path
        | None -> (
            match Cli_paths.existing_template_root () with
            | Some path -> Ok path
            | None ->
                Error
                  "could not find templates; run `loom paths` to inspect \
                   search paths")
      in
      match template_root with
      | Error message -> Error message
      | Ok template_root ->
          let src = Filename.concat template_root "minimal" in
          let dst = Filename.concat dir names.package_name in
          if not (Sys.file_exists src) then
            Error (Printf.sprintf "%s: No such file or directory" src)
          else if Sys.file_exists dst && not force then
            Error
              (Printf.sprintf "%s already exists; pass --force to overwrite" dst)
          else begin
            copy_tree names ~src ~dst;
            Ok dst
          end)
