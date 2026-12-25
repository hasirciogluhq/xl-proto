# xl-proto

Protobuf for [xlang](https://github.com/hasirciogluhq/xlang): the messages of
[xl-ulak](https://github.com/hasirciogluhq/xl-ulak) as Protobuf bytes, and `.proto` files in both directions.

[![ci](https://github.com/hasirciogluhq/xl-proto/actions/workflows/ci.yml/badge.svg)](https://github.com/hasirciogluhq/xl-proto/actions/workflows/ci.yml)

- Talks to programs in Go, Java, Python and every other language with Protobuf. The bytes are those of proto3.
- Needs no `.proto` file and no generated code: a struct with `@ulak` is enough. The `.proto` file for the others comes out of it.
- Starts from a `.proto` file too: it becomes Xlang source, or a definition at run time.
- Written in Xlang alone. CI compares it with the Protobuf library of Google on whole and on broken messages.

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-ulak
xl pkg add github.com/hasirciogluhq/xl-proto
xl pkg install
```

It needs xlc rc.19 or newer.

## Usage

```xlang
from "std" import String, Vec, Result, println
from "github.com/hasirciogluhq/xl-ulak" import ulak, create, modelOf
from "github.com/hasirciogluhq/xl-proto" import protoEncode, protoDecode, protoFiles

@ulak(package = "app.v1")
class User {
    @field(1) id: u64
    @field(2, max = 64) name: String
    @field(3, value = 18) age: i32
    @field(4) tags: Vec<String>
}

@entry fn main() -> i32 {
    local user = create<User>()
    user.name = String("Ada")

    local bytes = protoEncode(&user)
    switch protoDecode<User>(&bytes) {
        case Result.Ok(u) { println("{} is {} years old", u.name.asStr(), u.age) }
        case Result.Err(p) { println("refused: {}", p.text().asStr()) }
    }

    local catalog = modelOf<User>()
    for file in protoFiles(&catalog) { println("// {}\n{}", file.path.asStr(), file.text.asStr()) }
    return 0
}
```

The last lines print what the other side needs:

```proto
// app/v1.proto
syntax = "proto3";

package app.v1;

message User {
  uint64 id = 1;
  string name = 2;  // max 64
  optional int32 age = 3;  // 18 when missing
  repeated string tags = 4;
}
```

| | |
|---|---|
| `protoEncode(&v) -> String` | the Protobuf bytes of a message |
| `protoDecode<T>(&bytes) -> Result<T, Problem>` | reads and checks a message, with the rules of `@field` |
| `protoDecodeWithin<T>(&bytes, &limits)` | the same with your own `Limits` for size, depth and number of elements |
| `protoEncodeRecord`, `protoDecodeRecord`, `protoDecodeRecordWithin` | the same for a `Record` |
| `protoFiles(&catalog) -> Vec<ProtoFile>` | one `.proto` file for each package of a catalog, with `path` and `text` |
| `parseProto(text) -> Result<Catalog, Problem>` | the definitions in the text of one file |
| `parseProtoFiles(&files)` | the same for files that import each other |
| `xlangSource(&catalog) -> String` | definitions as Xlang source with `@ulak` |

`@ulak`, `@field`, the builder and `Problem` are those of xl-ulak.

## From a .proto file

```bash
xl run examples/convert.xl app/user.proto app/order.proto > messages.xl
```

in a checkout of this repository writes a module with a type for each message; [test/shop.proto](test/shop.proto) becomes
[test/shop.xl](test/shop.xl). Name each file the way the others import it. The files Google ships (`google/protobuf/timestamp.proto`
and so on) are built in.

- Only proto3 is read. Services, extensions and options other than `packed` and `deprecated` are passed over.
- `Outer.Inner` becomes `Outer_Inner`, in Xlang `OuterInner`. The bytes do not have these names.
- A field with the type of a message is an `Option`, because it may be missing.

## Types

| Xlang | Protobuf | with `zigzag` | with `fixed` |
|---|---|---|---|
| `i8`, `i16`, `i32` | `int32` | `sint32` | `sfixed32` |
| `i64` | `int64` | `sint64` | `sfixed64` |
| `u8`, `u16`, `u32` | `uint32` | | `fixed32` |
| `u64` | `uint64` | | `fixed64` |
| `f32`, `f64`, `bool` | `float`, `double`, `bool` | | |
| `String` | `string`, or `bytes` with the option `bytes` | | |
| an enum | an enum; its members get the name of the enum in front: `STATE_OPEN` | | |
| `Option<T>` | `optional` | | |
| `Vec<T>` | `repeated`; numbers are packed unless the field has `expanded` | | |
| an enum with payloads | `oneof` | | |

- A negative `i32` or `i64` takes ten bytes, as in every Protobuf library. Give fields that are often negative `zigzag`.
- A `map` is a `Vec` of messages with the fields 1, the key, and 2, the value, and the option `map` on it. The entries come in the
  order of the input, also when a key is there twice: the last one counts.
- A field with a default is `optional` in the `.proto` file, so that the other side also sends a zero.
- Unknown fields are kept when the message has an `@unknown` field, and are written behind the others.

## Development

```bash
test/run.sh <xlc> <stdlib dir>                  # what CI runs
PEER=<python with grpcio-tools> test/run.sh ... # and against the library of Google
```

| | |
|---|---|
| `src/writer.xl`, `src/reader.xl`, `src/message.xl` | the wire format, and the calls for messages and records |
| `src/text.xl` | `.proto` files out of definitions |
| `src/parse.xl`, `src/known.xl` | definitions out of `.proto` files; the files Google ships |
| `src/source.xl`, `src/names.xl` | Xlang source out of definitions |

CI runs the tests on Linux (x86-64, arm64) and Windows x86-64 with the newest `xlc` and stdlib releases. The macOS build is only
type-checked for now.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`. Merging its release pull request writes `CHANGELOG.md`, tags
the commit and creates the GitHub release.

## License

Apache 2.0
