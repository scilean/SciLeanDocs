import VersoManual
import NumLean

open Verso.Genre Manual
open Verso.Genre.Manual.InlineLean
open NumLean

set_option verso.code.warnLineLength 0

#doc (Manual) "NumLean Quickstart for NumPy Users" =>
%%%
tag := "numlean-quickstart"
%%%

This chapter walks through NumLean in the order of NumPy's quickstart. The main difference from
NumPy is that the shape of an array is part of its type, so a shape mismatch or an out-of-bounds
literal index is an error when the file is checked, not when the program runs.

```lean -show
namespace NumLeanQuickstart
```

# Setup
%%%
tag := "numlean-quickstart-setup"
%%%

NumLean needs Lean `v4.34.1` and Mathlib. In a Lake project, set `lean-toolchain` to
`leanprover/lean4:v4.34.1` and add the following to `lakefile.lean`:

```
package «my_project» where
  moreLeancArgs := #["-mfma", "-ffp-contract=off"]

require NumLean from git
  "https://github.com/scilean/NumLean.git" @ "v4.34.1"
```

The two flags are required in every package that depends on NumLean: NumLean's generic numerical
code is compiled in the calling package, and its rounding results assume that the C compiler does
not fuse a product and a sum into one operation. The resulting binaries need an x86-64 CPU with FMA3.

Fetch the dependencies and Mathlib's prebuilt files:

```
lake update
lake exe cache get
```

A file with the examples below starts with

```
import NumLean

open NumLean
```

Check it with `lake lean MyFile.lean`, or open it in an editor with the Lean extension.
`#check` prints the type of an expression and `#eval` runs it.

# The Basics
%%%
tag := "numlean-quickstart-basics"
%%%

An array literal is written with `⊞`, which is typed `\b+`:

```lean (name := checkVector)
#check ⊞[1.0, 2.0, 3.0]
```
```leanOutput checkVector
⊞[1.0, 2.0, 3.0] : Float^[3]
```

```lean (name := checkMatrix)
#check ⊞[[1.0, 2.0, 3.0], [4.0, 5.0, 6.0]]
```
```leanOutput checkMatrix
⊞[[1.0, 2.0, 3.0], [4.0, 5.0, 6.0]] : Float^[2, 3]
```

`Float^[2, 3]` is the type of matrices with two rows and three columns. It is notation for
{lean}`Tensor Float (Fin 2 × Fin 3)`: a tensor is indexed by a type, here pairs of a row index and a
column index. Where NumPy has the attributes `ndim`, `shape`, and `size`, NumLean has:

```lean
def M : Float^[3, 4] := ⊞ (i : Fin 3) (j : Fin 4) => 10.0 * i.val.toFloat + j.val.toFloat
```

```lean (name := attrShape)
#eval M.shape
```
```leanOutput attrShape
h(3,4)
```

```lean (name := attrRank)
#eval M.rank
```
```leanOutput attrRank
hp(•,•)
```

```lean (name := attrSize)
#eval M.shape.numel
```
```leanOutput attrSize
12
```

The elements are stored unboxed in {name}`Tensor.data`. For `Float`, that is a byte buffer:

```lean (name := attrData)
#check M.data
```
```leanOutput attrData
M.data : Buffer Float64
```

## Array Creation
%%%
tag := "numlean-quickstart-creation"
%%%

Besides literals, arrays come from a function on indices, written `⊞ i => …`. This is the general
construction and replaces most of NumPy's constructors, because the index type gives the shape:

```lean (name := ofFnEval)
#eval ⊞ (i : Fin 4) (j : Fin 3) => 10.0 * i.val.toFloat + j.val.toFloat
```
```leanOutput ofFnEval
[0.000000,1.000000,2.000000]
[10.000000,11.000000,12.000000]
[20.000000,21.000000,22.000000]
[30.000000,31.000000,32.000000]
```

The numerals `0` and `1` at an array type are `np.zeros` and `np.ones`. Note that `1` is the array
of all ones, not an identity matrix. {name}`Tensor.replicate` is `np.full`, and an identity matrix
is one line:

```lean (name := zerosEval)
#eval (0 : Float^[2, 3])
```
```leanOutput zerosEval
[0.000000,0.000000,0.000000]
[0.000000,0.000000,0.000000]
```

```lean (name := onesEval)
#eval (1 : Float^[2, 3])
```
```leanOutput onesEval
[1.000000,1.000000,1.000000]
[1.000000,1.000000,1.000000]
```

```lean (name := fullEval)
#eval (Tensor.replicate 7.0 : Float^[2, 2])
```
```leanOutput fullEval
[7.000000,7.000000]
[7.000000,7.000000]
```

```lean (name := eyeEval)
#eval ⊞ (i j : Fin 3) => if i = j then 1.0 else 0.0
```
```leanOutput eyeEval
[1.000000,0.000000,0.000000]
[0.000000,1.000000,0.000000]
[0.000000,0.000000,1.000000]
```

NumLean has no `arange` or `linspace`. They are short definitions, and they show that a dimension
does not have to be a literal: `n` is an ordinary value, which can come from the command line or a
file, and the type follows it.

```lean
def arange (n : Nat) : Float^[n] :=
  ⊞ i => i.val.toFloat

def linspace (lo hi : Float) (n : Nat) : Float^[n] :=
  ⊞ i => lo + (hi - lo) * i.val.toFloat / (n - 1).toFloat
```

```lean (name := arangeEval)
#eval arange 5
```
```leanOutput arangeEval
[0.000000,1.000000,2.000000,3.000000,4.000000]
```

```lean (name := linspaceEval)
#eval linspace 0.0 2.0 5
```
```leanOutput linspaceEval
[0.000000,0.500000,1.000000,1.500000,2.000000]
```

Nested literals must be rectangular:

```lean +error (name := illShaped)
#check ⊞[[1.0, 2], [3]]
```
```leanOutput illShaped
ill-shaped Tensor literal: expected sub-shape [2], got [1]
```

## Element Types
%%%
tag := "numlean-quickstart-element-types"
%%%

The element type plays the role of `dtype`, and it is fixed when the file is checked. `Float` is
NumPy's `float64`. Other scalars are chosen with a type annotation:

```lean (name := float32Eval)
#eval (⊞[1.5, 2.5] : Float32^[2])
```
```leanOutput float32Eval
[1.500000,2.500000]
```

```lean (name := uint8Eval)
#eval ⊞[(1 : UInt8), 2]
```
```leanOutput uint8Eval
[1,2]
```

```lean (name := complexEval)
#eval (⊞[⟨1.0, 2.0⟩, ⟨0.0, 1.0⟩] : Complex64^[2])[0]
```
```leanOutput complexEval
{ re := 1.000000, im := 2.000000 }
```

A bare integer literal is a `Nat`, which has no default storage, so `⊞[1, 2, 3]` needs a fixed-width
type such as `UInt8` above:

```lean +error (name := natLiteral)
#eval ⊞[1, 2, 3]
```
```leanOutput natLiteral
failed to synthesize instance of type class
  HasDefaultFlatRepr ℕ ?m.11

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```

There is no implicit promotion: an operation on a `Float32` array and a `Float` array is a type
error until one of them is converted.

## Printing Arrays

`#eval` prints a vector as a bracketed row and a matrix as one row per line. Higher ranks print one
matrix at a time, separated by `---`. There is no abbreviation of long arrays.

```lean (name := printRank3)
#eval ⊞[[[1.0, 2.0], [3.0, 4.0]], [[5.0, 6.0], [7.0, 8.0]]]
```
```leanOutput printRank3
[1.000000,2.000000]
[3.000000,4.000000]
---
[5.000000,6.000000]
[7.000000,8.000000]
```

# Basic Operations
%%%
tag := "numlean-quickstart-operations"
%%%

```lean
def a : Float^[4] := ⊞[20.0, 30, 40, 50]

def b : Float^[4] := arange 4
```

Addition, subtraction, and negation are entrywise. Multiplication by a scalar is written `•`, typed
`\smul`:

```lean (name := subEval)
#eval a - b
```
```leanOutput subEval
[20.000000,29.000000,38.000000,47.000000]
```

```lean (name := smulEval)
#eval 2.0 • a
```
```leanOutput smulEval
[40.000000,60.000000,80.000000,100.000000]
```

Arrays of different shapes do not add. The message comes when the file is checked, and it names the
two shapes:

```lean +error (name := badAdd)
#eval ⊞[1.0, 2] + ⊞[1.0, 2, 3]
```
```leanOutput badAdd
failed to synthesize instance of type class
  HAdd (Float^[2]) (Float^[3]) ?m.1

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```

There is no `*` on arrays. Python's `@` is `*ᵥ`, typed `*\_v`, for matrix-matrix, matrix-vector, and
vector-matrix products alike, and `np.dot` on vectors is {name}`Tensor.dot`:

```lean
def P : Float^[2, 2] := ⊞[[1.0, 1], [0, 1]]

def Q : Float^[2, 2] := ⊞[[2.0, 0], [3, 4]]
```

```lean (name := matMulEval)
#eval P *ᵥ Q
```
```leanOutput matMulEval
[5.000000,4.000000]
[3.000000,4.000000]
```

```lean (name := matVecEval)
#eval P *ᵥ ⊞[1.0, 2]
```
```leanOutput matVecEval
[3.000000,2.000000]
```

```lean (name := vecMatEval)
#eval ⊞[1.0, 2] *ᵥ P
```
```leanOutput vecMatEval
[1.000000,3.000000]
```

```lean (name := dotEval)
#eval a.dot b
```
```leanOutput dotEval
260.000000
```

The dimension shared by the two factors is checked:

```lean +error (name := badMatVec)
#eval P *ᵥ ⊞[1.0, 2, 3]
```
```leanOutput badMatVec
failed to synthesize instance of type class
  VMul (Float^[2, 2]) (Float^[3]) ?m.4

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```

Functions can be generic in the dimensions. The type then says how the shapes fit together, and a
caller with the wrong shapes does not compile:

```lean
def residual {m n : Nat} (A : Float^[m, n]) (x : Float^[n]) (y : Float^[m]) : Float^[m] :=
  A *ᵥ x - y
```

```lean (name := residualEval)
#eval residual M ⊞[1.0, 0, 0, 1] ⊞[1.0, 1, 1]
```
```leanOutput residualEval
[2.000000,22.000000,42.000000]
```

## Entrywise Functions

Entrywise operations, including NumPy's `a * b` and universal functions such as `np.sqrt`, are
written with `⊞` and an operation on the elements. Give the index type, or annotate the result:

```lean (name := entrywiseMul)
#eval ⊞ (i : Fin 4) => a[i] * b[i]
```
```leanOutput entrywiseMul
[0.000000,30.000000,80.000000,150.000000]
```

```lean (name := sqrtEval)
#eval (⊞ i => Float.sqrt a[i] : Float^[4])
```
```leanOutput sqrtEval
[4.472136,5.477226,6.324555,7.071068]
```

`np.where` is an `if`:

```lean (name := whereEval)
#eval ⊞ (i : Fin 4) => if a[i] > 25.0 then a[i] else 0.0
```
```leanOutput whereEval
[0.000000,30.000000,40.000000,50.000000]
```

## Sums and Norms

The sum is a method of views, which are described {ref "numlean-quickstart-views"}[below]; `toView`
makes a view of the whole array. {name}`Tensor.maxEntry` is the largest entry of a nonempty vector,
and `RNorm.rnorm` is the Euclidean norm:

```lean (name := sumEval)
#eval a.toView.sum
```
```leanOutput sumEval
140.000000
```

```lean (name := maxEval)
#eval a.maxEntry
```
```leanOutput maxEval
50.000000
```

```lean (name := normEval)
#eval RNorm.rnorm a
```
```leanOutput normEval
73.484692
```

`np.sum(M, axis=…)` is a sum over slices:

```lean (name := axisSumEval)
#eval ⊞ (i : Fin 3) => (M[i, :]&).sum
```
```leanOutput axisSumEval
[6.000000,46.000000,86.000000]
```

# Indexing, Slicing and Iterating
%%%
tag := "numlean-quickstart-indexing"
%%%

Indices start at zero. Several indices are separated by commas. There are no negative indices.

```lean (name := indexEval)
#eval a[2]
```
```leanOutput indexEval
40.000000
```

```lean (name := indexMatEval)
#eval M[1, 2]
```
```leanOutput indexMatEval
12.000000
```

Lean has to prove that a plain `a[i]` is in bounds, so a literal that is out of range does not check:

```lean +error (name := badIndex)
#eval a[4]
```
```leanOutput badIndex
failed to prove index is valid, possible solutions:
  - Use `have`-expressions to prove the index is valid
  - Use `a[i]!` notation instead, runtime check is performed, and 'Panic' error message is produced if index is not valid
  - Use `a[i]?` notation instead, result is an `Option` type
  - Use `a[i]'h` notation instead, where `h` is a proof that index is valid
⊢ 4 < 4
```

An index of type `Fin n` is in bounds by construction, which is why `a[i]` needs no proof inside
`⊞`. For an index computed at run time, `a[i]?` returns an `Option`:

```lean (name := indexOptEval)
#eval a[7]?
```
```leanOutput indexOptEval
none
```

A loop over a range of `Nat` gives the proof to Lean. Here the bound on `2 * i + 1` follows from the
range:

```lean (name := loopEval)
#eval show IO Unit from do
  for h : i in (0 : Nat)...2 do
    IO.println a[2 * i + 1]
```
```leanOutput loopEval
30.000000
50.000000
```

A loop can also run over the `Fin` indices of an array. Tensors have no iteration over elements, so
`for x in a` does not elaborate.

```lean (name := loopSumEval)
#eval Id.run do
  let mut s := 0.0
  for i in List.finRange 4 do
    s := s + a[i]
  return s
```
```leanOutput loopSumEval
140.000000
```

## Slices

A slice is written like NumPy's, followed by `&`. It produces a view; {name}`Tensor.View.extract`
copies the selection into a new array. Steps such as `::2` are not part of the notation.

```lean (name := sliceVec)
#eval (a[1:3]&).extract
```
```leanOutput sliceVec
[30.000000,40.000000]
```

```lean (name := sliceRow)
#eval (M[1, :]&).extract
```
```leanOutput sliceRow
[10.000000,11.000000,12.000000,13.000000]
```

```lean (name := sliceCol)
#eval (M[:, 2]&).extract
```
```leanOutput sliceCol
[2.000000,12.000000,22.000000]
```

```lean (name := sliceBlock)
#eval (M[1:3, 2:4]&).extract
```
```leanOutput sliceBlock
[12.000000,13.000000]
[22.000000,23.000000]
```

The result has the shape of the selection, and a literal range outside the array does not check. The
goal that fails is the bound on the range:

```lean
def topRows : Float^[2, 4] := (M[0:2, :]&).extract
```

```lean +error (name := badSlice)
#eval (M[0:5, :]&).extract
```
```leanOutput badSlice
unsolved goals
⊢ False
```

# Shape Manipulation
%%%
tag := "numlean-quickstart-shape"
%%%

{name}`Tensor.reshape` keeps the entries in row-major order and changes the shape. The new shape must
have the same number of entries, which Lean checks:

```lean (name := reshapeEval)
#eval M.reshape h(4, 3)
```
```leanOutput reshapeEval
[0.000000,1.000000,2.000000]
[3.000000,10.000000,11.000000]
[12.000000,13.000000,20.000000]
[21.000000,22.000000,23.000000]
```

```lean +error (name := badReshape)
#eval M.reshape h(5, 3)
```
```leanOutput badReshape
unsolved goals
⊢ False
```

For symbolic dimensions Lean tries to prove the equality of sizes by itself. When the sizes really
do depend on the values, test them; `np.reshape(x, (m, k))` raises an exception where this returns
`none`:

```lean
def flatten {m n : Nat} (A : Float^[m, n]) : Float^[m * n] :=
  A.reshape h(m * n)

def reshape? {n : Nat} (x : Float^[n]) (m k : Nat) : Option (Float^[m, k]) :=
  if h : n = m * k then some (x.reshape h(m, k) (by simpa using h)) else none
```

```lean (name := reshapeNone)
#eval (reshape? (arange 6) 2 4).isNone
```
```leanOutput reshapeNone
true
```

There is no `transpose` on tensors. It is the definition you would expect:

```lean
def transpose {m n : Nat} (A : Float^[m, n]) : Float^[n, m] :=
  ⊞ j i => A[i, j]
```

```lean (name := transposeEval)
#eval transpose M
```
```leanOutput transposeEval
[0.000000,10.000000,20.000000]
[1.000000,11.000000,21.000000]
[2.000000,12.000000,22.000000]
[3.000000,13.000000,23.000000]
```

## Stacking and Splitting

{name}`Tensor.append` joins vectors and {name}`Tensor.appendRows` is `np.vstack`. The sizes add up in
the type. {name}`Tensor.push` adds one entry.

```lean (name := appendEval)
#eval (⊞[1.0, 2]).append ⊞[3.0, 4, 5]
```
```leanOutput appendEval
[1.000000,2.000000,3.000000,4.000000,5.000000]
```

```lean (name := vstackCheck)
#check P.appendRows Q
```
```leanOutput vstackCheck
P.appendRows Q : Float^[2 + 2, 2]
```

```lean (name := vstackEval)
#eval P.appendRows Q
```
```leanOutput vstackEval
[1.000000,1.000000]
[0.000000,1.000000]
[2.000000,0.000000]
[3.000000,4.000000]
```

`np.hstack` is written out with `⊞`. Splitting is slicing: `(M[0:2, :]&).extract` and
`(M[2:3, :]&).extract` are the two parts of `np.vsplit(M, [2])`.

```lean
def hstack {m n k : Nat} (A : Float^[m, n]) (B : Float^[m, k]) : Float^[m, n + k] :=
  ⊞ i (j : Fin (n + k)) =>
    if h : j.val < n then A[i, (⟨j.val, h⟩ : Fin n)]
    else B[i, (⟨j.val - n, by omega⟩ : Fin k)]
```

```lean (name := hstackEval)
#eval hstack P Q
```
```leanOutput hstackEval
[1.000000,1.000000,2.000000,0.000000]
[0.000000,1.000000,3.000000,4.000000]
```

# Copies and Views
%%%
tag := "numlean-quickstart-views"
%%%

NumPy's distinction between a view and a copy decides whether a write is visible through another
name. In Lean that cannot happen, because values are immutable: an update gives a new value and
every other name keeps the old one.

```lean (name := valueSemantics)
#eval show IO Unit from do
  let x : Float^[3] := ⊞[1.0, 2, 3]
  let y := x.set (0 : Fin 3) 99.0
  IO.println x
  IO.println y
```
```leanOutput valueSemantics
[1.000000,2.000000,3.000000]
[99.000000,2.000000,3.000000]
```

The update above copies, since `x` is still used afterwards. If the array has no other reference, the
same update happens in place. A `let mut` variable in a `do` block is the usual way to write this,
with an assignment syntax close to NumPy's:

```lean (name := mutEval)
#eval Id.run do
  let mut x := a
  x[0] := 99.0
  x[1] := x[0] + 1.0
  return x
```
```leanOutput mutEval
[99.000000,100.000000,40.000000,50.000000]
```

A view such as `M[1, :]&` owns the array it selects from. Updating it and taking the array back with
`.data` is the equivalent of NumPy's `M[1, :] = 0`:

```lean (name := fillEval)
#eval ((M[1, :]&).fill 0.0).data
```
```leanOutput fillEval
[0.000000,1.000000,2.000000,3.000000]
[0.000000,0.000000,0.000000,0.000000]
[20.000000,21.000000,22.000000,23.000000]
```

```lean (name := addRowEval)
#eval ((M[1, :]&) + ⊞[1.0, 1, 1, 1]).data
```
```leanOutput addRowEval
[0.000000,1.000000,2.000000,3.000000]
[11.000000,12.000000,13.000000,14.000000]
[20.000000,21.000000,22.000000,23.000000]
```

Views also support `•` and {name}`Tensor.View.dot`. To update in place, use the parent array in no
other place afterwards, as with `set`.

# Broadcasting and Advanced Indexing
%%%
tag := "numlean-quickstart-advanced"
%%%

There is no automatic broadcasting, so adding a vector to each row of a matrix says which index goes
where:

```lean (name := broadcastEval)
#eval ⊞ (i : Fin 3) (j : Fin 4) => M[i, j] + a[j]
```
```leanOutput broadcastEval
[20.000000,31.000000,42.000000,53.000000]
[30.000000,41.000000,52.000000,63.000000]
[40.000000,51.000000,62.000000,73.000000]
```

Selecting entries by an array of indices, `x[[4, 1, 3]]`, is {name}`Tensor.gather` with a
{name}`Tensor.LookupMap`. The map is built from a table of indices, which {name}`Tensor.LookupMap.mk?`
validates once, so that `gather` needs no further bounds checks.

```lean (name := gatherEval)
#eval show IO Unit from do
  let x : Float^[5] := ⊞[10.0, 20, 30, 40, 50]
  let some map := Tensor.LookupMap.mk? 3 5 (Buffer.ofArray #[4, 1, 3])
    | IO.println "index out of range"
  IO.println (x.gather map)
```
```leanOutput gatherEval
[50.000000,20.000000,40.000000]
```

Selection by a boolean mask has no direct equivalent: the size of the result depends on the data, so
it has no static shape. Use `if` as in `np.where`, shown above, or collect the entries with a loop.

# NumPy to NumLean

:::table +header
*
  * NumPy
  * NumLean
*
  * `np.array([1., 2.])`
  * `⊞[1.0, 2.0]`
*
  * `np.zeros((2, 3))`
  * `(0 : Float^[2, 3])`
*
  * `np.ones((2, 3))`
  * `(1 : Float^[2, 3])`
*
  * `np.full((2, 2), 7.)`
  * `(Tensor.replicate 7.0 : Float^[2, 2])`
*
  * `np.eye(3)`
  * `⊞ (i j : Fin 3) => if i = j then 1.0 else 0.0`
*
  * `A.shape`
  * `A.shape`
*
  * `A.size`
  * `A.shape.numel`
*
  * `a + b`, `a - b`
  * `a + b`, `a - b`
*
  * `2 * a`
  * `2.0 • a`
*
  * `a * b`
  * `⊞ (i : Fin n) => a[i] * b[i]`
*
  * `A @ B`
  * `A *ᵥ B`
*
  * `np.dot(a, b)`
  * `a.dot b`
*
  * `np.sqrt(a)`
  * `⊞ (i : Fin n) => Float.sqrt a[i]`
*
  * `a.sum()`
  * `a.toView.sum`
*
  * `a.max()`
  * `a.maxEntry`
*
  * `np.linalg.norm(a)`
  * `RNorm.rnorm a`
*
  * `A[1, 2]`
  * `A[1, 2]`
*
  * `A[1:3, :]`
  * `(A[1:3, :]&).extract`
*
  * `A[1, :] = 0`
  * `((A[1, :]&).fill 0.0).data`
*
  * `A.reshape(4, 3)`
  * `A.reshape h(4, 3)`
*
  * `A.T`
  * `⊞ j i => A[i, j]`
*
  * `np.vstack([A, B])`
  * `A.appendRows B`
*
  * `np.concatenate([a, b])`
  * `a.append b`
*
  * `x[[4, 1, 3]]`
  * `x.gather map`
:::

The [reference documentation](../reference/) lists everything else.

```lean -show
end NumLeanQuickstart
```
