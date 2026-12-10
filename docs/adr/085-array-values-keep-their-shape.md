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
4. `ArrayLen` and indexing read the shape through one condition, `ArrayCells::measured_caller_shape`. A parameter of two or more dimensions that holds an array of another shape
   with the same number of dimensions and elements is indexed by that shape, for reads and writes (`Session::caller_shape` in
   `al-vm/src/interp.rs`; corpus PR 1900, assumption `array-param-caller-shape-index`). Rows and every other shape keep
   reading the declared type, as on main, until a probe measures them. `ArrayLen` of such a parameter answers the same
   shape for a constant and for another dimension. The rule reads no rank (the cells of two and of three dimensions follow it
   alike), so no number of dimensions is capped; the same holds for the runtime dimension of a variable, a parameter and
   a procedure result. A one-dimensional parameter answers the caller's length for a
   dimension that is not a constant (`ArrayLen_OneDimParam_SmallerArgument`). Every other shape keeps main: a constant
   dimension folds the declared length and another dimension is refused. A local, a global and a procedure result
   answer their declared shape (`:=` between arrays of another shape does not compile, must-not-compile 4019).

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
- Indexing a reshaped parameter uses the caller's shape (corpus PR 1900: 12 cases per BC major move from fail to pass).
  CopyArray already used the array the parameter holds: a one-dimensional source copies the caller's length, and a
  multi-dimensional source raises for every caller shape, as BC does.

## Open Questions

- A row of a reshaped parameter (`M[i]` of a parameter of another shape), a caller array with another number of elements
  or another number of dimensions, and a constant dimension of a one-dimensional parameter are not measured; all keep
  main's result. No cell measures four or more dimensions; they follow the rank-free rule of decision 4. Probe cells wanted: tests/neighbors/10152-arraylen-param-other-count/ (al-runner issue 10634).

## Conformance

- Corpus `collections/ArrayLenShapes.al` and `collections/ArrayLenRuntimeDim.al` (after the bump of corpus PR 1881), and
  `collections/ArrayParamIndex1D.al`, `ArrayParamIndex2D.al` and `ArrayParamIndex3D.al` (after the bump of corpus PR 1900).
- Unit tests in `al-builtins/src/native/tests.rs` (parameter of another shape) and the neighbor app
  `tests/neighbors/10152-arraylen-runtime-dimension/` and `tests/neighbors/10152-array-param-index/`.
