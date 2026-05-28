type env = [ `Development | `Test | `Production ]

type t =
  { env : env;
    secret_key : string option;
    public_dir : string }

let make ?(env = `Development) ?secret_key ?(public_dir = "public") () =
  { env; secret_key; public_dir }

let env t = t.env
let secret_key t = t.secret_key
let public_dir t = t.public_dir
