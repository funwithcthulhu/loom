open Cmdliner

let version = "0.1.0"
let print_paths () = Loom_cli.Cli_paths.candidates () |> List.iter print_endline

let doctor () =
  match Loom_cli.Doctor.run () with
  | Ok () -> ()
  | Error message ->
      prerr_endline message;
      exit 1

let new_project name dir force =
  match Loom_cli.Generator.create ~dir ~force name with
  | Ok path -> Printf.printf "created %s\n" path
  | Error message ->
      prerr_endline message;
      exit 1

let version_cmd =
  let doc = "Print the Loom version." in
  Cmd.v (Cmd.info "version" ~doc) Term.(const print_endline $ const version)

let paths_cmd =
  let doc = "Print template search paths." in
  Cmd.v (Cmd.info "paths" ~doc) Term.(const print_paths $ const ())

let doctor_cmd =
  let doc = "Check required local tools." in
  Cmd.v (Cmd.info "doctor" ~doc) Term.(const doctor $ const ())

let new_cmd =
  let doc = "Create a new Loom application." in
  let project_name =
    Arg.(required & pos 0 (some string) None & info [] ~docv:"NAME")
  in
  let dir = Arg.(value & opt string "." & info [ "dir" ] ~docv:"DIR") in
  let force =
    Arg.(
      value & flag
      & info [ "force" ] ~doc:"Overwrite files in an existing target directory.")
  in
  Cmd.v (Cmd.info "new" ~doc)
    Term.(const new_project $ project_name $ dir $ force)

let cmd =
  let doc = "Experimental OCaml web runtime and app generator." in
  Cmd.group
    (Cmd.info "loom" ~version ~doc)
    [ version_cmd; paths_cmd; doctor_cmd; new_cmd ]

let () = exit (Cmd.eval cmd)
