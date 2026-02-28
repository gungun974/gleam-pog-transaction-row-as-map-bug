import gleam/dynamic/decode
import gleam/erlang/process
import pog

pub fn main() -> Nil {
  let db_pool_name = process.new_name("db_pool")
  let assert Ok(pog_config) =
    pog.url_config(
      db_pool_name,
      "postgres://root:root@127.0.0.1:5432/main?sslmode=disable",
    )
  let assert Ok(_) =
    pog_config
    |> pog.rows_as_map(True)
    |> pog.pool_size(10)
    |> pog.start

  let db = pog.named_connection(db_pool_name)

  echo "TEST query outside transaction"

  let _ =
    pog.query("SELECT 'hoi' AS title;")
    |> pog.returning({
      use title <- decode.field("title", decode.string)
      decode.success(title)
    })
    |> pog.execute(db)
    |> echo
  // Ok(Returned(1, ["hoi"]))

  echo "TEST query inside transaction with Dictionary based decoder"

  let _ =
    pog.transaction(db, fn(tx) {
      let _ =
        pog.query("SELECT 'hoi' AS title;")
        |> pog.returning({
          use title <- decode.field("title", decode.string)
          decode.success(title)
        })
        |> pog.execute(tx)
        |> echo
      // Error(UnexpectedResultType([DecodeError("Dict", "Array", [])]))
    })

  echo "TEST query inside transaction with Array based decoder"

  let _ =
    pog.transaction(db, fn(tx) {
      let _ =
        pog.query("SELECT 'hoi' AS title;")
        |> pog.returning({
          use title <- decode.field(0, decode.string)
          decode.success(title)
        })
        |> pog.execute(tx)
        |> echo
      // Ok(Returned(1, ["hoi"]))
    })

  Nil
}
