import Lean

open Lean

/-- For the given root modules, prints one line per imported module, `M <module>`, and one line per
constant, `C <name> <module>`. Used by `scripts/build_reference.sh`. -/
unsafe def main (roots : List String) : IO Unit := do
  initSearchPath (← findSysroot)
  enableInitializersExecution
  let imports := roots.toArray.map fun root => Import.mk root.toName false true false
  let env ← importModules imports {} (leakEnv := true) (loadExts := true)
  let out ← IO.getStdout
  let modules := env.header.moduleNames
  for module in modules do
    out.putStrLn s!"M\t{module}"
  for (name, _) in env.constants.map₁.toList do
    if let some idx := env.getModuleIdxFor? name then
      unless name.isInternal do
        out.putStrLn s!"C\t{name}\t{modules[idx.toNat]!}"
