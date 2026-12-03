# ADR-085: Array values keep their shape

- Status: Accepted (accepted by the supervisor for Stefan, 2026-12-03)
- Date: 2026-12-03

## Context

ADR-010 makes the `Value` enum a seam. `Value::Array` holds `Rc<RefCell<Vec<Value>>>`: the elements, row-major, and
nothing else. The shape of an array (the length of each dimension) lives only in the declared type of the variable that
holds it (`RtType::Array(dims, _)`).

Real BC keeps the shape with the array. An array parameter reports the shape of the array the caller passed, not its
declared shape. Corpus PR 1881 (`tests/al-language/collections/ArrayLenShapes.al`, measured on BC 27.5, 28.5 and 29.0,
same values):

| Shape | BC result |
|---|---|
| `var M: array[3, 4]` called with `array[4, 3]` | `ArrayLen(M, 1)` = 4, `ArrayLen(M, 2)` = 3 (`ArrayLen_Param2D_Var_Transposed`) |
| same, called with `array[2, 6]` | 2 and 6 (`ArrayLen_Param2D_Var_Reshaped`) |
| by-value parameter, same callers | the same values (`ArrayLen_Param2D_Value_*`) |
| `array[2, 3, 4]` parameter called with `array[4, 3, 2]` | 4, 3, 2 (`ArrayLen_Param3D_Var_Reshaped`) |
| constant dimension | the same as a runtime dimension |

Main folds `ArrayLen(M, 1)` to the declared length 3. That is a wrong result (runner issue 10152, PR 10204). A runtime
`ArrayLen` cannot do better, because the value it gets has no shape.

## Decision

1. `Value::Array` holds `Rc<RefCell<ArrayCells>>` (`al-builtins/src/array_cells.rs`). `ArrayCells` is the element
   vector plus the dimensions it was made with. It derefs to `Vec<Value>`, so code that reads or writes elements is
   unchanged.
2. The shape is set where an array is made: `Value::default_for` and `Engine::default_value` (declared shape), a copy
   for a by-value parameter or `:=` (keeps the source's shape), a row of a multi-dimensional array (the dimensions the
   row spans), the login image (frozen and thawed with its shape). A vector made without a shape (`From<Vec<Value>>`)
   is one-dimensional.
3. `ArrayCells::dims()` answers `None` when the elements no longer fill the shape. A reader that needs the shape
   refuses then.
4. Only `ArrayLen` reads the shape in this ADR. Indexing (`M[i, j]`) and rows keep reading the declared type, as on main,
   until a probe measures indexing a reshaped parameter.

### Alternatives considered

- **Shape kept where the parameter is bound** (a side list in the frame, filled from the caller's declared type or the
  caller's own side list): additive, but the shape then has a second owner. Every transfer (by-value copy, `var`
  binding, passing a parameter on, a procedure result, a row) needs its own rule in the VM, and `ArrayLen` needs a new
  IR form to reach the frame. More code, more places to get wrong.
- **A new `Value::ShapedArray` variant**: additive, but every reader of `Value::Array` would need a second arm.
- **Shape as a hidden argument in the IR call**: changes the calling convention, a larger seam change than this one.

## Consequences

- Seven crates match `Value::Array` (al-builtins, al-data, al-deps, al-vm, al-testrun, al-test-cli, alrunner-cli). Most
  matches compile unchanged through `Deref`; the rest change one line each (PR 10204 touches 32 files, 913 lines added,
  85 removed, most of it tests and the neighbor app).
- Each array value is 16 bytes larger (a boxed dimension slice). Arrays are rare in hot paths.
- `ArrayLen` of a parameter, a procedure result and a runtime dimension can run (corpus PR 1881: 15 cases per BC major
  move from not run to pass).
- Indexing a reshaped parameter is not changed. If a probe shows BC indexes by the caller's shape, the reader changes in
  one place (`row_range` / the flat index in `al-vm/src/interp.rs`), because the shape is already in the value.

## Open Questions

- Indexing a reshaped parameter (M[i, j] on a transposed or reshaped var and by-value parameter) still uses the
  declared shape; corpus probe https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1900 measures it;
  if BC indexes by the caller's shape, the reader in al-vm/src/interp.rs changes in a follow-up PR. The probe's local
  runs (BC 27, 28 and 29, not yet pinned) show BC indexes by the caller's shape and bounds (al-runner issue 10215).

## Conformance

- Corpus `collections/ArrayLenShapes.al` and `collections/ArrayLenRuntimeDim.al` (after the bump of corpus PR 1881).
- Unit tests in `al-builtins/src/native/tests.rs` (parameter of another shape) and the neighbor app
  `tests/neighbors/10152-arraylen-runtime-dimension/`.
