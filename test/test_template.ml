let source_dir =
  Sys.getenv_opt "DUNE_SOURCEROOT" |> Option.value ~default:(Sys.getcwd ())

let template_root = Filename.concat source_dir "templates"
let target_root = Filename.concat source_dir "_build/test-generated"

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

let rec files_under root path =
  if Sys.is_directory path then
    Sys.readdir path |> Array.to_list |> List.sort String.compare
    |> List.concat_map (fun entry ->
        files_under root (Filename.concat path entry))
  else
    let prefix_length = String.length root + 1 in
    [ String.sub path prefix_length (String.length path - prefix_length) ]

let contains ~needle text =
  let needle_length = String.length needle in
  let text_length = String.length text in
  let rec loop index =
    index + needle_length <= text_length
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let create_or_fail ~dir project_name =
  match
    Loom_cli.Generator.create ~template_root ~dir ~force:true project_name
  with
  | Ok path -> path
  | Error message -> Alcotest.fail message

let test_name_replacement () =
  let names = Loom_cli.Generator.names "My Site" in
  let rendered =
    Loom_cli.Generator.replace_names names
      "{{project_name}} {{package_name}} {{module_name}}"
  in
  Alcotest.(check string) "rendered" "My Site my_site My_site" rendered

let test_new_creates_expected_files () =
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:true
      "sample_app"
  in
  let path =
    match result with Ok path -> path | Error message -> Alcotest.fail message
  in
  Alcotest.(check bool)
    "dune-project exists" true
    (Sys.file_exists (Filename.concat path "dune-project"));
  Alcotest.(check bool)
    "opam file exists" true
    (Sys.file_exists (Filename.concat path "sample_app.opam"));
  let expected_files =
    [
      "README.md";
      Filename.concat "bin" "dune";
      Filename.concat "bin" "main.ml";
      "dune-project";
      Filename.concat "lib" "app.ml";
      Filename.concat "lib" "dune";
      Filename.concat "public" "style.css";
      "sample_app.opam";
    ]
    |> List.sort String.compare
  in
  Alcotest.(check (list string))
    "generated files" expected_files (files_under path path);
  let main = read_file (Filename.concat path "bin/main.ml") in
  Alcotest.(check string)
    "main module" "let () =\n  Loom_dream.run Sample_app.App.app\n" main;
  let app = read_file (Filename.concat path (Filename.concat "lib" "app.ml")) in
  Alcotest.(check bool) "uses Page" true (contains ~needle:"Page.html" app);
  Alcotest.(check bool) "uses Router" true (contains ~needle:"Router.[" app)

let test_generated_files_are_buildable_shape () =
  let path =
    create_or_fail
      ~dir:(Filename.concat target_root "buildable-shape")
      "shape_app"
  in
  let dune_project = read_file (Filename.concat path "dune-project") in
  let bin_dune =
    read_file (Filename.concat path (Filename.concat "bin" "dune"))
  in
  let lib_dune =
    read_file (Filename.concat path (Filename.concat "lib" "dune"))
  in
  let app_ml =
    read_file (Filename.concat path (Filename.concat "lib" "app.ml"))
  in
  Alcotest.(check string)
    "dune-project name"
    "(lang dune 3.13)\n(name shape_app)\n(generate_opam_files false)\n"
    dune_project;
  Alcotest.(check string)
    "executable uses package library"
    "(executable\n\
    \ (public_name shape_app)\n\
    \ (name main)\n\
    \ (libraries shape_app loom.dream))\n"
    bin_dune;
  Alcotest.(check string)
    "library stanza"
    "(library\n (name shape_app)\n (modules app)\n (libraries loom))\n" lib_dune;
  Alcotest.(check bool)
    "app opens loom" true
    (contains ~needle:"open Loom" app_ml);
  List.iter
    (fun file ->
      let contents = read_file (Filename.concat path file) in
      Alcotest.(check bool)
        (file ^ " has no template tokens")
        false
        (contains ~needle:"{{" contents || contains ~needle:"}}" contents))
    (files_under path path)

let test_generated_output_is_deterministic () =
  let left =
    create_or_fail
      ~dir:(Filename.concat target_root "deterministic-left")
      "repeatable_app"
  in
  let right =
    create_or_fail
      ~dir:(Filename.concat target_root "deterministic-right")
      "repeatable_app"
  in
  let files = files_under left left in
  Alcotest.(check (list string)) "same files" files (files_under right right);
  List.iter
    (fun file ->
      Alcotest.(check string)
        file
        (read_file (Filename.concat left file))
        (read_file (Filename.concat right file)))
    files

let test_new_refuses_existing_target () =
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:true
      "existing_app"
  in
  let path =
    match result with Ok path -> path | Error message -> Alcotest.fail message
  in
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:false
      "existing_app"
  in
  Alcotest.(check (result reject string))
    "existing target"
    (Error (Printf.sprintf "%s already exists; pass --force to overwrite" path))
    result

let test_existing_user_file_is_not_overwritten () =
  let target = Filename.concat target_root "protected_app" in
  ensure_dir target;
  let readme = Filename.concat target "README.md" in
  write_file readme "do not overwrite\n";
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:false
      "protected_app"
  in
  Alcotest.(check (result reject string))
    "existing target"
    (Error
       (Printf.sprintf "%s already exists; pass --force to overwrite" target))
    result;
  Alcotest.(check string)
    "existing file" "do not overwrite\n" (read_file readme)

let test_blank_project_name_is_rejected () =
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:true "  "
  in
  Alcotest.(check (result reject string))
    "blank project name" (Error "project name must not be empty") result

let test_path_like_project_names_are_rejected () =
  List.iter
    (fun project_name ->
      let result =
        Loom_cli.Generator.create ~template_root ~dir:target_root ~force:true
          project_name
      in
      Alcotest.(check (result reject string))
        project_name (Error "project name must not contain path separators")
        result)
    [ "../bad"; "bad/name"; "bad\\name" ]

let test_missing_template_root_is_reported () =
  let missing_root = Filename.concat target_root "missing-template-root" in
  let result =
    Loom_cli.Generator.create ~template_root:missing_root ~dir:target_root
      ~force:true "missing_template"
  in
  Alcotest.(check (result reject string))
    "missing template"
    (Error
       (Printf.sprintf "%s: No such file or directory"
          (Filename.concat missing_root "minimal")))
    result

let () =
  Alcotest.run "template"
    [
      ( "replacement",
        [
          Alcotest.test_case "names" `Quick test_name_replacement;
          Alcotest.test_case "new creates files" `Quick
            test_new_creates_expected_files;
          Alcotest.test_case "generated files have build shape" `Quick
            test_generated_files_are_buildable_shape;
          Alcotest.test_case "generated output is deterministic" `Quick
            test_generated_output_is_deterministic;
          Alcotest.test_case "new refuses existing target" `Quick
            test_new_refuses_existing_target;
          Alcotest.test_case "existing user file is not overwritten" `Quick
            test_existing_user_file_is_not_overwritten;
          Alcotest.test_case "blank project name is rejected" `Quick
            test_blank_project_name_is_rejected;
          Alcotest.test_case "path-like project names are rejected" `Quick
            test_path_like_project_names_are_rejected;
          Alcotest.test_case "missing template root is reported" `Quick
            test_missing_template_root_is_reported;
        ] );
    ]
