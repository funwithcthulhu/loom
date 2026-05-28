let dev_templates_dir () =
  Filename.concat (Sys.getcwd ()) "templates"

let opam_templates_dir () =
  match Sys.getenv_opt "OPAM_SWITCH_PREFIX" with
  | None -> None
  | Some prefix -> Some (Filename.concat prefix "share/loom/templates")

let candidates () =
  let env_dir = Sys.getenv_opt "LOOM_TEMPLATE_DIR" in
  [ env_dir;
    Some (dev_templates_dir ());
    opam_templates_dir () ]
  |> List.filter_map Fun.id

let existing_template_root () =
  candidates ()
  |> List.find_opt (fun path ->
         Sys.file_exists (Filename.concat path "minimal"))
