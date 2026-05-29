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
  let main = read_file (Filename.concat path "bin/main.ml") in
  Alcotest.(check string)
    "main module" "let () =\n  Loom_dream.run Sample_app.App.app\n" main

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

let test_blank_project_name_is_rejected () =
  let result =
    Loom_cli.Generator.create ~template_root ~dir:target_root ~force:true "  "
  in
  Alcotest.(check (result reject string))
    "blank project name" (Error "project name must not be empty") result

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
          Alcotest.test_case "new refuses existing target" `Quick
            test_new_refuses_existing_target;
          Alcotest.test_case "blank project name is rejected" `Quick
            test_blank_project_name_is_rejected;
          Alcotest.test_case "missing template root is reported" `Quick
            test_missing_template_root_is_reported;
        ] );
    ]
