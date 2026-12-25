# xl-proto

Protobuf for the messages of xl-ulak, for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Design

- The library of Google decides what is right: which input is valid, and what it means. It is only a peer in the tests; the package
  links nothing.
- The writer and the reader have the methods `docs/formats.md` of xl-ulak lists. What a message is belongs there, not here.
- The input is not trusted: compare every length with what is left before using it.
- `test/shop.xl` is made by `examples/convert.xl` from `test/shop.proto`; make it again when `src/source.xl` changes.

## Tests

A unit test is a `@test fn` in the module it tests, inside `#if test`, with `assert!` or `same` of `src/testing.xl`. Only the fuzzer,
the examples and the comparison with Python are separate programs.

## Development

```sh
test/run.sh <xlc> <stdlib dir>   # what CI runs; ULAK=<checkout> uses a local xl-ulak, PEER=<python> adds the library of Google
```
