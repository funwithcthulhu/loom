let html ?status ~title body = Response.html ?status (Html.page ~title body)
let render ~title body = Html.page ~title body
